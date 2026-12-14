# Copilot privacy acceptance

Development database inspection: no existing ai_conversations rows. Existing membership-only policies allow organization-wide conversation/message access. API continuation now checks created_by, but this alone does not protect direct Data API access.

Required: restrict internal Copilot conversations to their creator and current organization membership, including SELECT, INSERT and UPDATE checks; restrict message access via matching conversation and organization; prevent creator reassignment and client spoofing of privileged message roles. Review other agent channels before changing shared policies. Test same-user access, same-company other-user denial, cross-company denial, removed-member denial, and forged message/ownership denial. Check both API and direct database access. No production changes authorized. This document records a blocker, not a completed fix.
