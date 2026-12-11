#!/usr/bin/env python3
"""Generate candidate schema SQL from reviewed metadata; never connects to a database."""
import json
from pathlib import Path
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
# ACL restoration remains deliberately excluded until reviewed.
print("ROLLBACK;")
