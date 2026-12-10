revoke all privileges on public.ai_conversations, public.ai_messages from anon;
revoke truncate, delete, trigger, references on public.ai_conversations from authenticated;
revoke update, delete, truncate, trigger, references on public.ai_messages from authenticated;
