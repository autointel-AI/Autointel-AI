-- Keep AI conversation history within the creator's access boundary.
-- Workspace owners can review all workspace conversations; other members can
-- read and update only conversations they created.
DROP POLICY IF EXISTS "Organization members can view AI conversations"
  ON public.ai_conversations;
DROP POLICY IF EXISTS "Organization members can update AI conversations"
  ON public.ai_conversations;
DROP POLICY IF EXISTS "Organization members can create AI conversations"
  ON public.ai_conversations;

CREATE POLICY ai_conversations_creator_or_owner_select
ON public.ai_conversations FOR SELECT TO authenticated
USING (
  EXISTS (
    SELECT 1
    FROM public.organization_memberships m
    WHERE m.organization_id = ai_conversations.organization_id
      AND m.user_id = (SELECT auth.uid())
      AND (m.role = 'owner' OR ai_conversations.created_by = (SELECT auth.uid()))
  )
);

CREATE POLICY ai_conversations_creator_or_owner_insert
ON public.ai_conversations FOR INSERT TO authenticated
WITH CHECK (
  created_by = (SELECT auth.uid())
  AND EXISTS (
    SELECT 1
    FROM public.organization_memberships m
    WHERE m.organization_id = ai_conversations.organization_id
      AND m.user_id = (SELECT auth.uid())
  )
);

CREATE POLICY ai_conversations_creator_or_owner_update
ON public.ai_conversations FOR UPDATE TO authenticated
USING (
  EXISTS (
    SELECT 1
    FROM public.organization_memberships m
    WHERE m.organization_id = ai_conversations.organization_id
      AND m.user_id = (SELECT auth.uid())
      AND (m.role = 'owner' OR ai_conversations.created_by = (SELECT auth.uid()))
  )
)
WITH CHECK (
  EXISTS (
    SELECT 1
    FROM public.organization_memberships m
    WHERE m.organization_id = ai_conversations.organization_id
      AND m.user_id = (SELECT auth.uid())
      AND (m.role = 'owner' OR ai_conversations.created_by = (SELECT auth.uid()))
  )
);

DROP POLICY IF EXISTS "Organization members can view AI messages"
  ON public.ai_messages;
DROP POLICY IF EXISTS "Organization members can add AI messages"
  ON public.ai_messages;

CREATE POLICY ai_messages_creator_or_owner_select
ON public.ai_messages FOR SELECT TO authenticated
USING (
  EXISTS (
    SELECT 1
    FROM public.ai_conversations c
    JOIN public.organization_memberships m
      ON m.organization_id = c.organization_id
    WHERE c.id = ai_messages.conversation_id
      AND c.organization_id = ai_messages.organization_id
      AND m.user_id = (SELECT auth.uid())
      AND (m.role = 'owner' OR c.created_by = (SELECT auth.uid()))
  )
);

CREATE POLICY ai_messages_creator_or_owner_insert
ON public.ai_messages FOR INSERT TO authenticated
WITH CHECK (
  role IN ('user','assistant')
  AND EXISTS (
    SELECT 1
    FROM public.ai_conversations c
    JOIN public.organization_memberships m
      ON m.organization_id = c.organization_id
    WHERE c.id = ai_messages.conversation_id
      AND c.organization_id = ai_messages.organization_id
      AND m.user_id = (SELECT auth.uid())
      AND (m.role = 'owner' OR c.created_by = (SELECT auth.uid()))
  )
);
