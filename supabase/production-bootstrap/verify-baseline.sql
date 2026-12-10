-- Read-only structural smoke check. Counts alone do not establish schema equivalence.
select metric, expected, actual, expected = actual as matches from (
 select 'public tables' as metric, 73::bigint as expected, (select count(*) from pg_tables where schemaname='public') as actual
 union all select 'public tables without RLS',0,(select count(*) from pg_tables where schemaname='public' and not rowsecurity)
 union all select 'public relations with columns',82,(select count(distinct table_name) from information_schema.columns where table_schema='public')
 union all select 'public columns',1069,(select count(*) from information_schema.columns where table_schema='public')
 union all select 'public indexes',401,(select count(*) from pg_indexes where schemaname='public')
 union all select 'public constraints',554,(select count(*) from pg_constraint c join pg_namespace n on n.oid=c.connamespace where n.nspname='public')
 union all select 'public custom triggers',48,(select count(*) from pg_trigger t join pg_class c on c.oid=t.tgrelid join pg_namespace n on n.oid=c.relnamespace where n.nspname='public' and not t.tgisinternal)
 union all select 'public policies',342,(select count(*) from pg_policies where schemaname='public')
 union all select 'storage policies',2,(select count(*) from pg_policies where schemaname='storage')
) checks order by metric;
