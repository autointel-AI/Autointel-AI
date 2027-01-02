#!/usr/bin/env python3
"""Compare application function definitions and effective ACLs in disposable CI."""
import json, os, subprocess
from pathlib import Path
root=Path(__file__).resolve().parents[1]/"supabase/production-bootstrap"
expected=json.loads((root/"current-function-definitions.json").read_text())
query="""SELECT coalesce(json_agg(q),'[]'::json) FROM (
SELECT n.nspname AS schema_name,p.proname AS name,pg_get_function_identity_arguments(p.oid) AS arguments,
pg_get_functiondef(p.oid) AS definition,pg_get_userbyid(p.proowner) AS owner,
p.prosecdef AS security_definer,p.proacl::text AS acl
FROM pg_proc p JOIN pg_namespace n ON n.oid=p.pronamespace
WHERE n.nspname IN ('public','private') AND p.prokind='f'
AND NOT EXISTS (SELECT 1 FROM pg_depend d WHERE d.classid='pg_proc'::regclass AND d.objid=p.oid AND d.deptype='e')
) q"""
actual=json.loads(subprocess.check_output(["psql","postgresql://postgres@127.0.0.1:54322/postgres","-XAt","-v","ON_ERROR_STOP=1","-c",query],env={**os.environ,"PGPASSWORD":"postgres"},text=True))
def keyed(rows):
    result={}
    for row in rows:
        r=dict(row)
        r["acl"]=sorted(r["acl"].strip("{}").split(",")) if r["acl"] is not None else ["=X/postgres","postgres=X/postgres"]
        result[(r["schema_name"],r["name"],r["arguments"])]=r
    return result
e,a=keyed(expected),keyed(actual)
missing=sorted(e.keys()-a.keys()); extra=sorted(a.keys()-e.keys())
changed=sorted(k for k in e.keys() & a.keys() if e[k]!=a[k])
assert not missing and not extra and not changed,(missing,extra,changed)
print("Verified",len(e),"function definitions and effective ACLs")
