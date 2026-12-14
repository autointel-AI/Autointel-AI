-- Draft only; not deployed. Preserve existing non-internal agent workflows.
-- Restrictive policies combine with existing membership policies.
create policy copilot_private_conversations_select on public.ai_conversations
as restrictive for select to authenticated
using (direction is distinct from 'internal' or created_by = (select auth.uid()));
create policy copilot_private_conversations_insert on public.ai_conversations
as restrictive for insert to authenticated
with check (direction is distinct from 'internal' or created_by = (select auth.uid()));
create policy copilot_private_conversations_update on public.ai_conversations
as restrictive for update to authenticated
using (direction is distinct from 'internal' or created_by = (select auth.uid()))
with check (direction is distinct from 'internal' or created_by = (select auth.uid()));
create policy copilot_private_messages_select on public.ai_messages
as restrictive for select to authenticated
using (exists (select 1 from public.ai_conversations c where c.id = ai_messages.conversation_id and c.organization_id = ai_messages.organization_id));
create policy copilot_private_messages_insert on public.ai_messages
as restrictive for insert to authenticated
with check (exists (select 1 from public.ai_conversations c where c.id = ai_messages.conversation_id and c.organization_id = ai_messages.organization_id));
-- Before applying: prevent changes to conversation direction/creator that could
-- bypass privacy; audit anonymous grants, other channels, message role spoofing,
-- and both backend writers. Test all denial paths. Not a complete fix.

-- Prevent authenticated clients from changing privacy-defining fields.
-- Table-level UPDATE must be revoked before column-level grants can constrain it.
revoke update on public.ai_conversations from authenticated;
grant update (status, subject, assigned_to, ended_at, metadata) on public.ai_conversations to authenticated;
-- Verify inherited grants and all callers before applying. Message role spoofing remains open.

-- Remove anonymous direct table access; authenticated RLS remains required.
revoke all privileges on public.ai_conversations, public.ai_messages from anon;
-- Messages are append-only for authenticated clients.
revoke update, delete, truncate on public.ai_messages from authenticated;
-- Verify effective privileges, including PUBLIC and inherited grants.

revoke truncate, delete, trigger, references on public.ai_conversations from authenticated;
revoke trigger, references on public.ai_messages from authenticated;
