#!/usr/bin/env python3
"""Generate noncustomer production catalog seed SQL; no provider credentials."""
import json
from pathlib import Path
root = Path(__file__).resolve().parents[1] / "supabase/production-bootstrap"
print("BEGIN;")
for table, file, key, count in [
    ("subscription_plans", "reviewed-plan-seed.json", "plan_code", 4),
    ("subscription_catalog", "reviewed-catalog-seed.json", "product_code", 21),
]:
    rows = json.loads((root / file).read_text())
    assert len(rows) == count
    assert len({row[key] for row in rows}) == count
    if table == "subscription_plans":
        assert all(row["trial_days"] == 30 for row in rows)
    for row in rows:
        cols = list(row)
        assert all(c.isidentifier() for c in cols)
        def literal(v):
            if v is None: return "NULL"
            if isinstance(v, bool): return "TRUE" if v else "FALSE"
            if isinstance(v, int): return str(v)
            if isinstance(v, (list, dict)): return literal(json.dumps(v)) + "::jsonb"
            return "'" + v.replace("'", "''") + "'"
        print(f"INSERT INTO public.{table} ({', '.join(cols)}) VALUES ({', '.join(literal(row[c]) for c in cols)}) ON CONFLICT ({key}) DO NOTHING;")
print("COMMIT;")
