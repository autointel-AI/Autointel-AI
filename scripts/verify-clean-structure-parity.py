#!/usr/bin/env python3
"""Compare application columns and constraints against reviewed metadata in disposable CI."""
import json, os, subprocess
from pathlib import Path
root=Path(__file__).resolve().parents[1]/"supabase/production-bootstrap"
def compare(name, keys, query):
    expected=json.loads((root/("current-"+name+".json")).read_text())
    actual=json.loads(subprocess.check_output(["psql","postgresql://postgres@127.0.0.1:54322/postgres","-XAt","-v","ON_ERROR_STOP=1","-c","SELECT coalesce(json_agg(q),'[]'::json) FROM ("+query+") q"],env={**os.environ,"PGPASSWORD":"postgres"},text=True))
    def keyed(rows): return {tuple(r[k] for k in keys):r for r in rows}
    if name == 'constraint-definitions':
        expected_by_key=keyed(expected)
        for row in actual:
            pretty=row.pop('pretty_definition')
            original=expected_by_key.get(tuple(row[k] for k in keys), {})
            if pretty == original.get('definition'):
                row['definition']=pretty
    e,a=keyed(expected),keyed(actual)
    missing=sorted(e.keys()-a.keys()); extra=sorted(a.keys()-e.keys())
    changed=sorted(k for k in e.keys() & a.keys() if e[k]!=a[k])
    for k in changed[:5]: print('Expected:', e[k], 'Actual:', a[k], flush=True)
    assert not missing and not extra and not changed, (name,missing,extra,changed)
    print(name, len(e), "exact matches")
compare("column-definitions",("name","column_name"),"""
SELECT c.relname AS name,a.attname AS column_name,format_type(a.atttypid,a.atttypmod) AS data_type,
a.attnotnull AS not_null,pg_get_expr(d.adbin,d.adrelid) AS default_expression,
a.attidentity::text AS identity_kind,a.attgenerated::text AS generated_kind
FROM pg_class c JOIN pg_namespace n ON n.oid=c.relnamespace
JOIN pg_attribute a ON a.attrelid=c.oid LEFT JOIN pg_attrdef d ON d.adrelid=c.oid AND d.adnum=a.attnum
WHERE n.nspname='public' AND c.relkind IN ('r','p') AND a.attnum>0 AND NOT a.attisdropped
""")
compare("constraint-definitions",("table_name","name"),"""
SELECT c.relname AS table_name,k.conname AS name,k.contype::text AS type,
pg_get_constraintdef(k.oid,false) AS definition,pg_get_constraintdef(k.oid,true) AS pretty_definition,k.convalidated AS validated
FROM pg_constraint k JOIN pg_class c ON c.oid=k.conrelid JOIN pg_namespace n ON n.oid=c.relnamespace
WHERE n.nspname='public' AND c.relkind IN ('r','p')
""")
