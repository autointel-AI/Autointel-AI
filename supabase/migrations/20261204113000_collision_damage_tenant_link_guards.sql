-- Prevent cross-workspace references between collision cases, vehicles, customers, branches and estimates.
create unique index if not exists collision_damage_cases_id_org_uidx
  on public.collision_damage_cases (id, organization_id);
create unique index if not exists collision_estimates_id_org_uidx
  on public.collision_estimates (id, organization_id);

alter table public.collision_damage_cases
  drop constraint if exists collision_damage_cases_branch_id_fkey,
  drop constraint if exists collision_damage_cases_customer_id_fkey,
  drop constraint if exists collision_damage_cases_vehicle_id_fkey,
  drop constraint if exists collision_damage_cases_collision_estimate_id_fkey;

alter table public.collision_damage_cases
  add constraint collision_damage_cases_branch_org_fk
    foreign key (branch_id, organization_id)
    references public.organization_branches (id, organization_id),
  add constraint collision_damage_cases_customer_org_fk
    foreign key (customer_id, organization_id)
    references public.customers (id, organization_id),
  add constraint collision_damage_cases_vehicle_org_fk
    foreign key (vehicle_id, organization_id)
    references public.vehicles (id, organization_id),
  add constraint collision_damage_cases_estimate_org_fk
    foreign key (collision_estimate_id, organization_id)
    references public.collision_estimates (id, organization_id);

alter table public.collision_damage_photos
  drop constraint if exists collision_damage_photos_damage_case_id_fkey;
alter table public.collision_damage_photos
  add constraint collision_damage_photos_case_org_fk
    foreign key (damage_case_id, organization_id)
    references public.collision_damage_cases (id, organization_id)
    on delete cascade;

alter table public.collision_estimates
  drop constraint if exists collision_estimates_damage_case_id_fkey;
alter table public.collision_estimates
  add constraint collision_estimates_damage_case_org_fk
    foreign key (damage_case_id, organization_id)
    references public.collision_damage_cases (id, organization_id);
