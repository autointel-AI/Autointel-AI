create policy "Users can view their own AI usage" on public.ai_usage_events
for select to authenticated using (
  user_id=(select auth.uid()) and exists (
    select 1 from public.organization_memberships m
    where m.organization_id=ai_usage_events.organization_id and m.user_id=(select auth.uid())
  )
);
