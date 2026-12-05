-- Ensure collision image object access follows the same subscription gate as case records.
drop policy if exists "Collision members read damage photos" on storage.objects;
create policy "Collision members read damage photos"
on storage.objects for select to authenticated
using (
  bucket_id='collision-damage'
  and exists (
    select 1 from public.organization_memberships m
    where m.organization_id::text = split_part(name,'/',1)
      and m.user_id = (select auth.uid())
      and private.has_org_module_access(m.organization_id, array['collision_suite']::text[])
  )
);

drop policy if exists "Collision members upload damage photos" on storage.objects;
create policy "Collision members upload damage photos"
on storage.objects for insert to authenticated
with check (
  bucket_id='collision-damage'
  and exists (
    select 1 from public.organization_memberships m
    where m.organization_id::text = split_part(name,'/',1)
      and m.user_id = (select auth.uid())
      and m.role = any(array['owner','admin','body_shop','technician']::text[])
      and private.has_org_module_access(m.organization_id, array['collision_suite']::text[])
  )
);

drop policy if exists "Collision damage members view photos" on public.collision_damage_photos;
create policy "Collision damage members view photos"
on public.collision_damage_photos for select to authenticated
using (
  exists (
    select 1 from public.collision_damage_cases c
    join public.organization_memberships m on m.organization_id = c.organization_id
    where c.id = collision_damage_photos.damage_case_id
      and c.organization_id = collision_damage_photos.organization_id
      and m.user_id = (select auth.uid())
      and (
        c.branch_id is null
        or private.is_org_admin(c.organization_id)
        or exists (
          select 1 from public.organization_branch_memberships bm
          where bm.organization_id = c.organization_id
            and bm.branch_id = c.branch_id
            and bm.user_id = (select auth.uid())
            and coalesce(bm.department,'general') = any(array['general','collision','body_shop']::text[])
        )
      )
  )
  and private.has_org_module_access(organization_id, array['collision_suite']::text[])
);

drop policy if exists "Collision damage members add photos" on public.collision_damage_photos;
create policy "Collision damage members add photos"
on public.collision_damage_photos for insert to authenticated
with check (
  created_by = (select auth.uid())
  and exists (
    select 1 from public.collision_damage_cases c
    join public.organization_memberships m on m.organization_id = c.organization_id
    where c.id = collision_damage_photos.damage_case_id
      and c.organization_id = collision_damage_photos.organization_id
      and m.user_id = (select auth.uid())
      and m.role = any(array['owner','admin','body_shop','technician']::text[])
      and (
        c.branch_id is null
        or private.is_org_admin(c.organization_id)
        or exists (
          select 1 from public.organization_branch_memberships bm
          where bm.organization_id = c.organization_id
            and bm.branch_id = c.branch_id
            and bm.user_id = (select auth.uid())
            and coalesce(bm.department,'general') = any(array['general','collision','body_shop']::text[])
        )
      )
  )
  and private.has_org_module_access(organization_id, array['collision_suite']::text[])
);
