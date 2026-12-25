#!/usr/bin/env python3
"""Compare reconstructed indexes, triggers and views in disposable CI."""
import json, os, subprocess
from pathlib import Path
root=Path(__file__).resolve().parents[1]/"supabase/production-bootstrap"
def compare(name,keys,query):
    expected=json.loads((root/("current-"+name+".json")).read_text())
    actual=json.loads(subprocess.check_output(["psql","postgresql://postgres@127.0.0.1:54322/postgres","-XAt","-v","ON_ERROR_STOP=1","-c","SELECT coalesce(json_agg(q),'[]'::json) FROM ("+query+") q"],env={**os.environ,"PGPASSWORD":"postgres"},text=True))
    def keyed(rows): return {tuple(r[k] for k in keys):r for r in rows}
    if name == 'trigger-definitions':
        original=keyed(expected)
        for row in actual:
            pretty=row.pop('pretty_definition')
            if pretty == original.get(tuple(row[k] for k in keys), {}).get('definition'):
                row['definition']=pretty
    e,a=keyed(expected),keyed(actual)
    for k in sorted(e.keys() & a.keys()):
        if e[k]!=a[k]:
            print('Expected:',e[k],'Actual:',a[k],flush=True)
            break
    assert e==a,(name,sorted(e.keys()-a.keys()),sorted(a.keys()-e.keys()),sorted(k for k in e.keys() & a.keys() if e[k]!=a[k]))
    print(name,len(e),"exact matches")
compare("index-definitions",("table_name","name"),"""
SELECT t.relname AS table_name,c.relname AS name,pg_get_indexdef(i.indexrelid) AS definition,
i.indisvalid AS valid,EXISTS(SELECT 1 FROM pg_constraint k WHERE k.conindid=i.indexrelid AND k.contype IN ('p','u','x')) AS constraint_backed
FROM pg_index i JOIN pg_class t ON t.oid=i.indrelid JOIN pg_class c ON c.oid=i.indexrelid JOIN pg_namespace n ON n.oid=t.relnamespace WHERE n.nspname='public'
""")
compare("trigger-definitions",("table_name","name"),"""
SELECT n.nspname AS schema_name,c.relname AS table_name,t.tgname AS name,pg_get_triggerdef(t.oid,false) AS definition,pg_get_triggerdef(t.oid,true) AS pretty_definition,t.tgenabled::text AS enabled
FROM pg_trigger t JOIN pg_class c ON c.oid=t.tgrelid JOIN pg_namespace n ON n.oid=c.relnamespace WHERE n.nspname='public' AND NOT t.tgisinternal
""")
compare("view-definitions",("name",),"""
SELECT c.relname AS name,pg_get_viewdef(c.oid,true) AS definition,c.reloptions AS options
FROM pg_class c JOIN pg_namespace n ON n.oid=c.relnamespace WHERE n.nspname='public' AND c.relkind='v'
""")
