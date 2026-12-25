#!/usr/bin/env python3
"""Compare all public policies and reviewed storage policies on disposable CI only."""
import json
import os
import subprocess
from pathlib import Path
root = Path(__file__).resolve().parents[1]
expected = json.loads((root / "supabase/production-bootstrap/current-policy-definitions.json").read_text())
assert len(expected) == 344
query = """SELECT coalesce(json_agg(p),'[]'::json) FROM (
 SELECT schemaname,tablename,policyname,permissive,roles::text AS roles,cmd,qual,with_check
 FROM pg_policies WHERE schemaname='public' OR (schemaname='storage' AND tablename='objects')
) p"""
actual = json.loads(subprocess.check_output(["psql","postgresql://postgres@127.0.0.1:54322/postgres","-XAt","-v","ON_ERROR_STOP=1","-c",query],env={**os.environ,"PGPASSWORD":"postgres"},text=True))
def key(p): return (p["schemaname"],p["tablename"],p["policyname"])
e={key(p):p for p in expected}
a={key(p):p for p in actual}
missing=sorted(e.keys()-a.keys())
extra=sorted(a.keys()-e.keys())
changed=sorted(k for k in e.keys() & a.keys() if e[k]!=a[k])
assert not missing and not extra and not changed, (missing,extra,changed)
print("Verified exact definitions for all 344 reviewed policies")
