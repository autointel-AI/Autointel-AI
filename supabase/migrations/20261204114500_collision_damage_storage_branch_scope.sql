-- Storage object access must respect the same branch boundary as collision case metadata.
drop policy if exists "Collision members read damage photos" on storage.objects;
create policy "Collision members read damage photos"
on storage.objects for select to authenticated
using (
  bucket_id='collision-damage'
  and exists (
    select 1
    from public.organization_memberships m
    join public.collision_damage_cases c
      on c.organization_id=m.organization_id
     and c.id::text=split_part(name,'/',2)
    where m.organization_id::text=split_part(name,'/',1)
      and m.user_id=(select auth.uid())
      and private.has_org_module_access(m.organization_id,array['collision_suite']::text[])
      and (
        c.branch_id is null
        or private.is_org_admin(c.organization_id)
        or exists (
          select 1 from public.organization_branch_memberships bm
          where bm.organization_id=c.organization_id
            and bm.branch_id=c.branch_id
            and bm.user_id=(select auth.uid())
            and coalesce(bm.department,'general')=any(array['general','collision','body_shop']::text[])
        )
      )
  )
);

drop policy if exists "Collision members upload damage photos" on storage.objects;
create policy "Collision members upload damage photos"
on storage.objects for insert to authenticated
with check (
  bucket_id='collision-damage'
  and exists (
    select 1
    from public.organization_memberships m
    join public.collision_damage_cases c
      on c.organization_id=m.organization_id
     and c.id::text=split_part(name,'/',2)
    where m.organization_id::text=split_part(name,'/',1)
      and m.user_id=(select auth.uid())
      and m.role=any(array['owner','admin','body_shop','technician']::text[])
      and private.has_org_module_access(m.organization_id,array['collision_suite']::text[])
      and (
        c.branch_id is null
        or private.is_org_admin(c.organization_id)
        or exists (
          select 1 from public.organization_branch_memberships bm
          where bm.organization_id=c.organization_id
            and bm.branch_id=c.branch_id
            and bm.user_id=(select auth.uid())
            and coalesce(bm.department,'general')=any(array['general','collision','body_shop']::text[])
        )
      )
  )
);
