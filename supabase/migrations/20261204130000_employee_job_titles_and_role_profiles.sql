-- Separate the employee's job title from the security role used for access control.
alter table public.organization_memberships
  add column if not exists job_title text not null default 'Employee';
alter table public.organization_employee_invites
  add column if not exists job_title text not null default 'Employee';

alter table public.organization_memberships
  drop constraint if exists organization_memberships_job_title_check,
  add constraint organization_memberships_job_title_check
  check (job_title = any (array[
    'Owner','General Manager','Sales Manager','Sales Representative',
    'Finance Manager','Finance Specialist','Service Manager','Service Advisor',
    'Technician','Parts Manager','Parts Specialist','Collision Manager',
    'Estimator','Collision Technician','Rental Manager','Rental Agent',
    'Dispatcher','Tow Operator','Branch Manager','Employee'
  ]::text[]));

alter table public.organization_employee_invites
  drop constraint if exists organization_employee_invites_job_title_check,
  add constraint organization_employee_invites_job_title_check
  check (job_title = any (array[
    'General Manager','Sales Manager','Sales Representative',
    'Finance Manager','Finance Specialist','Service Manager','Service Advisor',
    'Technician','Parts Manager','Parts Specialist','Collision Manager',
    'Estimator','Collision Technician','Rental Manager','Rental Agent',
    'Dispatcher','Tow Operator','Branch Manager','Employee'
  ]::text[]));

update public.organization_memberships
set job_title = case
  when role='owner' then 'Owner'
  when role='admin' then 'General Manager'
  when role='technician' then 'Technician'
  when role='dispatcher' then 'Dispatcher'
  when role='driver' then 'Tow Operator'
  else 'Employee'
end
where job_title='Employee';
