-- Remove inherited/default non-read privileges from signed-in users.
revoke all on public.parts_catalog_entries, public.parts_catalog_fitments, public.parts_catalog_diagrams, public.parts_catalog_diagram_callouts from anon, authenticated;
grant select on public.parts_catalog_entries, public.parts_catalog_fitments, public.parts_catalog_diagrams, public.parts_catalog_diagram_callouts to authenticated;
grant all on public.parts_catalog_entries, public.parts_catalog_fitments, public.parts_catalog_diagrams, public.parts_catalog_diagram_callouts to service_role;
