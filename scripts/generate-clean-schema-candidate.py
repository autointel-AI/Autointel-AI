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
# Deliberately roll back: views, policies, ACLs, triggers and storage prerequisites
# must be assembled and reviewed before any persistent installation.
print("ROLLBACK;")
