#!/usr/bin/env python3
"""Generate candidate schema SQL from reviewed metadata; never connects to a database."""
import json
from pathlib import Path
import sys
assert sys.argv[1:] in ([], ["--disposable-ci"], ["--production-review"])
production_review = sys.argv[1:] == ["--production-review"]
root = Path(__file__).resolve().parents[1] / "supabase/production-bootstrap"
def load(name):
    return json.loads((root / ("current-" + name + ".json")).read_text())
def ident(s):
    return '"' + s.replace('"', '""') + '"'
def rel(s):
    return 'public.' + ident(s)
def stmt(s):
    return s.rstrip().rstrip(';') + ';'
tables=load("schema-inventory")["tables"]
cols=load("column-definitions")
assert len(tables)==73 and len(cols)==985 and all(t["rls"] for t in tables)
assert not any(c["identity_kind"] or c["generated_kind"] for c in cols)
print("BEGIN;\nCREATE SCHEMA IF NOT EXISTS private;\nSET LOCAL check_function_bodies = off;")
for t in tables:
    name=t["name"]
    definitions=[]
    for c in cols:
        if c["name"] != name: continue
        d=ident(c["column_name"])+" "+c["data_type"]
        if c["default_expression"] is not None: d+=" DEFAULT "+c["default_expression"]
        if c["not_null"]: d+=" NOT NULL"
        definitions.append(d)
    assert len(definitions)==int(t["columns"])
    print("CREATE TABLE "+rel(name)+" (\n  "+",\n  ".join(definitions)+"\n);")
    print("ALTER TABLE "+rel(name)+" ENABLE ROW LEVEL SECURITY;")
    if t["force_rls"]: print("ALTER TABLE "+rel(name)+" FORCE ROW LEVEL SECURITY;")
    print("REVOKE ALL ON "+rel(name)+" FROM PUBLIC, anon, authenticated, service_role;")
for f in load("function-definitions"):
    print(stmt(f["definition"]))
    print("REVOKE ALL ON FUNCTION "+ident(f["schema_name"])+"."+ident(f["name"])+"("+f["arguments"]+") FROM PUBLIC, anon, authenticated, service_role;")
constraints=load("constraint-definitions")
for c in constraints:
    if c["type"]=="f": continue
    print(stmt("ALTER TABLE "+rel(c["table_name"])+" ADD CONSTRAINT "+ident(c["name"])+" "+c["definition"]))
for i in load("index-definitions"):
    assert i["valid"]
    if not i["constraint_backed"]: print(stmt(i["definition"]))
for c in constraints:
    if c["type"]=="f": print(stmt("ALTER TABLE "+rel(c["table_name"])+" ADD CONSTRAINT "+ident(c["name"])+" "+c["definition"]))
# Restore views and RLS before granting any access.
for v in load("view-definitions"):
    options=v["options"] or []
    assert "security_invoker=true" in options
    print(stmt("CREATE VIEW "+rel(v["name"])+" WITH ("+", ".join(options)+") AS "+v["definition"]))
    print("REVOKE ALL ON "+rel(v["name"])+" FROM PUBLIC, anon, authenticated, service_role;")
for p in load("policy-definitions"):
    roles=p["roles"].strip("{}").split(",")
    assert all(r in ("public","anon","authenticated","service_role","postgres") for r in roles)
    target=ident(p["schemaname"])+"."+ident(p["tablename"])
    print("DROP POLICY IF EXISTS "+ident(p["policyname"])+" ON "+target+";")
    d="CREATE POLICY "+ident(p["policyname"])+" ON "+target+" AS "+p["permissive"]+" FOR "+p["cmd"]+" TO "+", ".join("PUBLIC" if r=="public" else ident(r) for r in roles)
    if p["qual"] is not None: d+=" USING ("+p["qual"]+")"
    if p["with_check"] is not None: d+=" WITH CHECK ("+p["with_check"]+")"
    print(stmt(d))
for t in load("trigger-definitions"):
    print(stmt(t["definition"]))
    mode={"O":"ENABLE","D":"DISABLE","R":"ENABLE REPLICA","A":"ENABLE ALWAYS"}[t["enabled"]]
    print("ALTER TABLE "+rel(t["table_name"])+" "+mode+" TRIGGER "+ident(t["name"])+";")
# Restore explicit application ACLs only after RLS and views exist.
def role(s):
    assert s in ("PUBLIC","postgres","anon","authenticated","service_role")
    return "PUBLIC" if s=="PUBLIC" else ident(s)
for g in load("relation-grants"):
    assert g["grantor"]=="postgres"
    if g["grantee"]=="postgres": continue
    print("GRANT "+g["privilege_type"]+" ON TABLE "+rel(g["table_name"])+" TO "+role(g["grantee"])+(" WITH GRANT OPTION" if g["is_grantable"]=="YES" else "")+";")
for g in load("explicit-column-grants"):
    assert g["grantor"]=="postgres"
    print("GRANT "+g["privilege_type"]+" ("+ident(g["column_name"])+") ON TABLE "+rel(g["table_name"])+" TO "+role(g["grantee"])+(" WITH GRANT OPTION" if g["is_grantable"] else "")+";")
for f in load("function-definitions"):
    assert f["owner"]=="postgres"
    target=ident(f["schema_name"])+"."+ident(f["name"])+"("+f["arguments"]+")"
    entries=f["acl"].strip("{}").split(",") if f["acl"] is not None else ["=X/postgres","postgres=X/postgres"]
    for entry in entries:
        grantee, rights=entry.split("=")
        assert rights in ("X/postgres","X*/postgres")
        if grantee=="postgres": continue
        print("GRANT EXECUTE ON FUNCTION "+target+" TO "+role(grantee or "PUBLIC")+(" WITH GRANT OPTION" if rights.startswith("X*") else "")+";")
# Restore private schema ACL exactly; leave managed public schema ownership alone.
private=next(s for s in load("schema-grants") if s["name"]=="private")
assert private["owner"]=="postgres" and private["acl"]=="{postgres=UC/postgres,authenticated=U/postgres}"
print("REVOKE ALL ON SCHEMA private FROM PUBLIC, anon, authenticated, service_role;")
print("GRANT USAGE ON SCHEMA private TO authenticated;")
# Assert counts before rolling back. Counts are not a substitute for semantic comparison.
print("""DO $verify$
BEGIN
 IF (SELECT count(*) FROM pg_tables WHERE schemaname='public') <> 73 THEN RAISE EXCEPTION 'table count mismatch'; END IF;
 IF EXISTS (SELECT 1 FROM pg_tables WHERE schemaname='public' AND NOT rowsecurity) THEN RAISE EXCEPTION 'RLS missing'; END IF;
 IF (SELECT count(*) FROM pg_policies WHERE schemaname='public') <> 342 THEN RAISE EXCEPTION 'policy count mismatch'; END IF;
 IF (SELECT count(*) FROM pg_views WHERE schemaname='public') <> 9 THEN RAISE EXCEPTION 'view count mismatch'; END IF;
END $verify$;""")
# Restore only reviewed storage configuration, never stored objects.
def literal(s):
    return "'" + s.replace("'", "''") + "'"
for b in ([] if production_review else load("storage-buckets")):
    assert not b["public"] and b["id"]=="vehicle-inspection-media"
    mime="ARRAY["+ ", ".join(literal(m) for m in b["allowed_mime_types"])+"]::text[]"
    print("INSERT INTO storage.buckets (id,name,public,file_size_limit,allowed_mime_types) VALUES ("+literal(b["id"])+","+literal(b["name"])+",false,"+str(int(b["file_size_limit"]))+","+mime+") ON CONFLICT (id) DO UPDATE SET name=excluded.name,public=false,file_size_limit=excluded.file_size_limit,allowed_mime_types=excluded.allowed_mime_types;")
if not production_review: print("""DO $storage$
BEGIN
 IF NOT EXISTS (SELECT 1 FROM storage.buckets WHERE id='vehicle-inspection-media' AND name='vehicle-inspection-media' AND NOT public AND file_size_limit=12582912 AND allowed_mime_types @> ARRAY['image/jpeg','image/png','image/webp','image/heic']::text[] AND cardinality(allowed_mime_types)=4) THEN RAISE EXCEPTION 'private media bucket missing'; END IF;
END $storage$;""")
# Semantic permission tests remain a separate gate.
# Persistent mode is exclusively for the disposable CI database.
print("COMMIT;" if sys.argv[1:] == ["--disposable-ci"] else "ROLLBACK;")
