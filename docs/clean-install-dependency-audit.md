# Clean-install dependency audit
Candidate 1af025bd64b3704dbea7a20905b07d22b50217b6.
Static comparison of explicit CREATE TABLE statements against the committed schema baseline identified these candidates for missing prerequisites:
- collision_estimates
- employee_time_breaks
- employee_time_entries
- employee_time_entry_audit
- follow_up_schedules
- organization_branch_memberships
- organization_branches
- organization_employee_invites
- organization_plan_subscriptions
- organization_subscription_requests
- organization_subscriptions
- platform_admins
- subscription_plans
- user_notifications

This is a lexical scan, not proof of absence: check dynamic DDL, renames, dependencies and original migration history before restoring any definition. Restore constraints, RLS, policies, grants, triggers and required seed data from reviewed sources; do not copy customer data or development identities. Keep production untouched until isolated replay and semantic verification pass.
