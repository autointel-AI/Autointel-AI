#!/usr/bin/env python3
"""Verify explicit application privileges on the disposable CI database."""
import json, os, subprocess
from pathlib import Path
root=Path(__file__).resolve().parents[1]/"supabase/production-bootstrap"
def compare(name,query):
    expected=json.loads((root/("current-"+name+".json")).read_text())
    actual=json.loads(subprocess.check_output(["psql","postgresql://postgres@127.0.0.1:54322/postgres","-XAt","-v","ON_ERROR_STOP=1","-c","SELECT coalesce(json_agg(q),'[]'::json) FROM ("+query+") q"],env={**os.environ,"PGPASSWORD":"postgres"},text=True))
    def normalized(rows): return {json.dumps(r,sort_keys=True) for r in rows}
    e,a=normalized(expected),normalized(actual)
    assert e==a,(name,"missing",sorted(e-a)[:20],"extra",sorted(a-e)[:20])
    print(name,len(e),"exact matches")
compare("relation-grants","""
SELECT table_schema,table_name,grantor,grantee,privilege_type,is_grantable
FROM information_schema.table_privileges WHERE table_schema='public'
""")
compare("explicit-column-grants","""
SELECT c.relname AS table_name,a.attname AS column_name,
pg_get_userbyid(x.grantor) AS grantor,
CASE WHEN x.grantee=0 THEN 'PUBLIC' ELSE pg_get_userbyid(x.grantee) END AS grantee,
x.privilege_type,x.is_grantable
FROM pg_attribute a JOIN pg_class c ON c.oid=a.attrelid
JOIN pg_namespace n ON n.oid=c.relnamespace
CROSS JOIN LATERAL aclexplode(a.attacl) x
WHERE n.nspname='public' AND a.attnum>0 AND NOT a.attisdropped
""")
