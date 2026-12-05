-- Only verified catalog records with commercial reuse rights are visible to tenants.
drop policy if exists "Authenticated users can read parts catalog entries" on public.parts_catalog_entries;
create policy "Authenticated users can read parts catalog entries"
 on public.parts_catalog_entries for select to authenticated
 using (verification_status='verified' and commercial_reuse_allowed=true and source_rights_status in ('open_commercial','permission_granted'));

drop policy if exists "Authenticated users can read parts catalog fitments" on public.parts_catalog_fitments;
create policy "Authenticated users can read parts catalog fitments"
 on public.parts_catalog_fitments for select to authenticated
 using (
  verification_status='verified' and commercial_reuse_allowed=true and source_rights_status in ('open_commercial','permission_granted')
  and exists (select 1 from public.parts_catalog_entries e where e.id=catalog_entry_id
   and e.verification_status='verified' and e.commercial_reuse_allowed=true
   and e.source_rights_status in ('open_commercial','permission_granted'))
 );

drop policy if exists "Authenticated users can read parts catalog diagrams" on public.parts_catalog_diagrams;
create policy "Authenticated users can read parts catalog diagrams"
 on public.parts_catalog_diagrams for select to authenticated
 using (verification_status='verified' and commercial_reuse_allowed=true and source_rights_status in ('open_commercial','permission_granted'));

drop policy if exists "Authenticated users can read parts catalog callouts" on public.parts_catalog_diagram_callouts;
create policy "Authenticated users can read parts catalog callouts"
 on public.parts_catalog_diagram_callouts for select to authenticated
 using (
  exists (select 1 from public.parts_catalog_entries e where e.id=catalog_entry_id
   and e.verification_status='verified' and e.commercial_reuse_allowed=true
   and e.source_rights_status in ('open_commercial','permission_granted'))
  and exists (select 1 from public.parts_catalog_diagrams d where d.id=diagram_id
   and d.verification_status='verified' and d.commercial_reuse_allowed=true
   and d.source_rights_status in ('open_commercial','permission_granted'))
 );
