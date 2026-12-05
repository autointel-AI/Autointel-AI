-- Branch-level employee assignments and audited employee time clock.
create table if not exists public.organization_branch_memberships (
  id uuid primary key default gen_random_uuid(),
  organization_id uuid not null,
  branch_id uuid not null,
  user_id uuid not null,
  department text,
  assigned_by uuid references auth.users(id) on delete set null,
  created_at timestamptz not null default now(),
  constraint organization_branch_memberships_unique unique (organization_id, branch_id, user_id),
  constraint organization_branch_memberships_branch_fk
    foreign key (branch_id, organization_id)
    references public.organization_branches (id, organization_id) on delete cascade,
  constraint organization_branch_memberships_member_fk
    foreign key (organization_id, user_id)
    references public.organization_memberships (organization_id, user_id) on delete cascade
);
create index if not exists organization_branch_memberships_user_idx
  on public.organization_branch_memberships (organization_id, user_id);
alter table public.organization_branch_memberships enable row level security;
drop policy if exists "Members view own branch assignments" on public.organization_branch_memberships;
create policy "Members view own branch assignments"
  on public.organization_branch_memberships for select to authenticated
  using (user_id = (select auth.uid()) or private.is_org_admin(organization_id));
drop policy if exists "Admins manage branch assignments" on public.organization_branch_memberships;
create policy "Admins manage branch assignments"
  on public.organization_branch_memberships for all to authenticated
  using (private.is_org_admin(organization_id))
  with check (private.is_org_admin(organization_id)
    and (assigned_by is null or assigned_by = (select auth.uid())));
grant select, insert, update, delete on public.organization_branch_memberships to authenticated;

create table if not exists public.employee_time_entries (
  id uuid primary key default gen_random_uuid(),
  organization_id uuid not null references public.organizations(id) on delete cascade,
  user_id uuid not null,
  branch_id uuid,
  department text,
  clocked_in_at timestamptz not null default now(),
  clocked_out_at timestamptz,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  constraint employee_time_entries_id_org_unique unique (id, organization_id),
  constraint employee_time_entries_member_fk
    foreign key (organization_id, user_id)
    references public.organization_memberships (organization_id, user_id) on delete restrict,
  constraint employee_time_entries_branch_fk
    foreign key (branch_id, organization_id)
    references public.organization_branches (id, organization_id) on delete restrict,
  constraint employee_time_entries_time_check
    check (clocked_out_at is null or clocked_out_at > clocked_in_at)
);
create unique index if not exists employee_time_entries_one_open_shift_uidx
  on public.employee_time_entries (organization_id, user_id)
  where clocked_out_at is null;
create index if not exists employee_time_entries_org_user_time_idx
  on public.employee_time_entries (organization_id, user_id, clocked_in_at desc);
create index if not exists employee_time_entries_org_branch_time_idx
  on public.employee_time_entries (organization_id, branch_id, clocked_in_at desc);
alter table public.employee_time_entries enable row level security;
drop policy if exists "Employees and admins view time entries" on public.employee_time_entries;
create policy "Employees and admins view time entries"
  on public.employee_time_entries for select to authenticated
  using (user_id = (select auth.uid()) or private.is_org_admin(organization_id));
grant select on public.employee_time_entries to authenticated;
revoke insert, update, delete on public.employee_time_entries from authenticated, anon, public;

create table if not exists public.employee_time_breaks (
  id uuid primary key default gen_random_uuid(),
  organization_id uuid not null,
  time_entry_id uuid not null,
  break_type text not null default 'unpaid' check (break_type in ('paid','unpaid')),
  started_at timestamptz not null default now(),
  ended_at timestamptz,
  created_at timestamptz not null default now(),
  constraint employee_time_breaks_entry_fk
    foreign key (time_entry_id, organization_id)
    references public.employee_time_entries (id, organization_id) on delete cascade,
  constraint employee_time_breaks_time_check
    check (ended_at is null or ended_at > started_at)
);
create unique index if not exists employee_time_breaks_one_open_uidx
  on public.employee_time_breaks (time_entry_id) where ended_at is null;
create index if not exists employee_time_breaks_org_entry_idx
  on public.employee_time_breaks (organization_id, time_entry_id, started_at);
alter table public.employee_time_breaks enable row level security;
drop policy if exists "Employees and admins view time breaks" on public.employee_time_breaks;
create policy "Employees and admins view time breaks"
  on public.employee_time_breaks for select to authenticated
  using (exists (
    select 1 from public.employee_time_entries e
    where e.id = employee_time_breaks.time_entry_id
      and e.organization_id = employee_time_breaks.organization_id
      and (e.user_id = (select auth.uid()) or private.is_org_admin(e.organization_id))
  ));
grant select on public.employee_time_breaks to authenticated;
revoke insert, update, delete on public.employee_time_breaks from authenticated, anon, public;

create table if not exists public.employee_time_entry_audit (
  id uuid primary key default gen_random_uuid(),
  organization_id uuid not null,
  time_entry_id uuid not null,
  actor_user_id uuid references auth.users(id) on delete set null,
  action text not null check (action in ('clock_in','clock_out','break_start','break_end','manager_correction')),
  before_data jsonb,
  after_data jsonb,
  reason text,
  created_at timestamptz not null default now(),
  constraint employee_time_entry_audit_entry_fk
    foreign key (time_entry_id, organization_id)
    references public.employee_time_entries (id, organization_id) on delete cascade
);
create index if not exists employee_time_entry_audit_entry_idx
  on public.employee_time_entry_audit (organization_id, time_entry_id, created_at desc);
alter table public.employee_time_entry_audit enable row level security;
drop policy if exists "Employees and admins view time audit" on public.employee_time_entry_audit;
create policy "Employees and admins view time audit"
  on public.employee_time_entry_audit for select to authenticated
  using (exists (
    select 1 from public.employee_time_entries e
    where e.id = employee_time_entry_audit.time_entry_id
      and e.organization_id = employee_time_entry_audit.organization_id
      and (e.user_id = (select auth.uid()) or private.is_org_admin(e.organization_id))
  ));
grant select on public.employee_time_entry_audit to authenticated;
revoke insert, update, delete on public.employee_time_entry_audit from authenticated, anon, public;

create or replace function public.employee_clock_in(p_organization_id uuid, p_branch_id uuid default null, p_department text default null)
returns uuid language plpgsql security definer set search_path = public, private, pg_temp as $$
declare v_user uuid := auth.uid(); v_id uuid;
begin
  if v_user is null then raise exception 'Authentication required'; end if;
  if not exists (select 1 from public.organization_memberships m where m.organization_id=p_organization_id and m.user_id=v_user) then
    raise exception 'You are not a member of this workspace';
  end if;
  if p_branch_id is not null and not exists (
    select 1 from public.organization_branches b
    where b.id=p_branch_id and b.organization_id=p_organization_id and b.is_active
      and (exists(select 1 from public.organization_branch_memberships bm where bm.organization_id=p_organization_id and bm.branch_id=p_branch_id and bm.user_id=v_user)
        or exists(select 1 from public.organization_memberships m where m.organization_id=p_organization_id and m.user_id=v_user and m.role in ('owner','admin')))
  ) then raise exception 'You are not assigned to this active branch'; end if;
  insert into public.employee_time_entries(organization_id,user_id,branch_id,department)
  values(p_organization_id,v_user,p_branch_id,nullif(btrim(p_department),''))
  returning id into v_id;
  insert into public.employee_time_entry_audit(organization_id,time_entry_id,actor_user_id,action,after_data)
  values(p_organization_id,v_id,v_user,'clock_in',jsonb_build_object('clocked_in_at',now(),'branch_id',p_branch_id,'department',p_department));
  return v_id;
end; $$;

create or replace function public.employee_start_break(p_time_entry_id uuid, p_break_type text default 'unpaid')
returns uuid language plpgsql security definer set search_path = public, private, pg_temp as $$
declare v_user uuid := auth.uid(); v_org uuid; v_break uuid;
begin
  select organization_id into v_org from public.employee_time_entries
    where id=p_time_entry_id and user_id=v_user and clocked_out_at is null for update;
  if v_org is null then raise exception 'No active shift found'; end if;
  if p_break_type not in ('paid','unpaid') then raise exception 'Invalid break type'; end if;
  insert into public.employee_time_breaks(organization_id,time_entry_id,break_type)
    values(v_org,p_time_entry_id,p_break_type) returning id into v_break;
  insert into public.employee_time_entry_audit(organization_id,time_entry_id,actor_user_id,action,after_data)
    values(v_org,p_time_entry_id,v_user,'break_start',jsonb_build_object('break_id',v_break,'break_type',p_break_type,'started_at',now()));
  return v_break;
end; $$;

create or replace function public.employee_end_break(p_time_entry_id uuid)
returns void language plpgsql security definer set search_path = public, private, pg_temp as $$
declare v_user uuid := auth.uid(); v_org uuid; v_break uuid; v_before jsonb;
begin
  select organization_id into v_org from public.employee_time_entries
    where id=p_time_entry_id and user_id=v_user and clocked_out_at is null for update;
  if v_org is null then raise exception 'No active shift found'; end if;
  select id,jsonb_build_object('break_type',break_type,'started_at',started_at) into v_break,v_before
    from public.employee_time_breaks where time_entry_id=p_time_entry_id and ended_at is null for update;
  if v_break is null then raise exception 'No active break found'; end if;
  update public.employee_time_breaks set ended_at=now() where id=v_break;
  insert into public.employee_time_entry_audit(organization_id,time_entry_id,actor_user_id,action,before_data,after_data)
    values(v_org,p_time_entry_id,v_user,'break_end',v_before,jsonb_build_object('break_id',v_break,'ended_at',now()));
end; $$;

create or replace function public.employee_clock_out(p_time_entry_id uuid)
returns void language plpgsql security definer set search_path = public, private, pg_temp as $$
declare v_user uuid := auth.uid(); v_org uuid; v_before jsonb; v_break uuid;
begin
  select organization_id,jsonb_build_object('clocked_in_at',clocked_in_at,'branch_id',branch_id,'department',department)
    into v_org,v_before from public.employee_time_entries
    where id=p_time_entry_id and user_id=v_user and clocked_out_at is null for update;
  if v_org is null then raise exception 'No active shift found'; end if;
  update public.employee_time_breaks set ended_at=now()
    where time_entry_id=p_time_entry_id and ended_at is null returning id into v_break;
  update public.employee_time_entries set clocked_out_at=now(),updated_at=now() where id=p_time_entry_id;
  insert into public.employee_time_entry_audit(organization_id,time_entry_id,actor_user_id,action,before_data,after_data)
    values(v_org,p_time_entry_id,v_user,'clock_out',v_before,jsonb_build_object('clocked_out_at',now(),'auto_closed_break_id',v_break));
end; $$;

create or replace function public.employee_manager_correct_time(
  p_time_entry_id uuid, p_clocked_in_at timestamptz, p_clocked_out_at timestamptz, p_reason text
) returns void language plpgsql security definer set search_path = public, private, pg_temp as $$
declare v_user uuid := auth.uid(); v_org uuid; v_before jsonb;
begin
  if v_user is null or length(btrim(coalesce(p_reason,''))) < 8 then raise exception 'A correction reason of at least 8 characters is required'; end if;
  select organization_id,jsonb_build_object('clocked_in_at',clocked_in_at,'clocked_out_at',clocked_out_at)
    into v_org,v_before from public.employee_time_entries where id=p_time_entry_id for update;
  if v_org is null then raise exception 'Time entry not found'; end if;
  if not exists(select 1 from public.organization_memberships m where m.organization_id=v_org and m.user_id=v_user and m.role in ('owner','admin')) then
    raise exception 'Only workspace owners and admins can correct time entries';
  end if;
  if p_clocked_in_at is null or (p_clocked_out_at is not null and p_clocked_out_at<=p_clocked_in_at) then raise exception 'Invalid corrected time range'; end if;
  update public.employee_time_entries set clocked_in_at=p_clocked_in_at,clocked_out_at=p_clocked_out_at,updated_at=now() where id=p_time_entry_id;
  insert into public.employee_time_entry_audit(organization_id,time_entry_id,actor_user_id,action,before_data,after_data,reason)
    values(v_org,p_time_entry_id,v_user,'manager_correction',v_before,jsonb_build_object('clocked_in_at',p_clocked_in_at,'clocked_out_at',p_clocked_out_at),btrim(p_reason));
end; $$;

revoke all on function public.employee_clock_in(uuid,uuid,text) from public, anon;
revoke all on function public.employee_start_break(uuid,text) from public, anon;
revoke all on function public.employee_end_break(uuid) from public, anon;
revoke all on function public.employee_clock_out(uuid) from public, anon;
revoke all on function public.employee_manager_correct_time(uuid,timestamptz,timestamptz,text) from public, anon;
grant execute on function public.employee_clock_in(uuid,uuid,text) to authenticated;
grant execute on function public.employee_start_break(uuid,text) to authenticated;
grant execute on function public.employee_end_break(uuid) to authenticated;
grant execute on function public.employee_clock_out(uuid) to authenticated;
grant execute on function public.employee_manager_correct_time(uuid,timestamptz,timestamptz,text) to authenticated;
