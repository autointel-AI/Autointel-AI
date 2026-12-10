# Trial and build acceptance

Development project iseyjqytytbsdzshsqpz. Synthetic SQL transactions verified: first owner membership creates 30-day trial claim and trialing subscription; founder flag bypasses trial creation; two workspaces share one claim and identical expiry; new workspace after expired claim receives suspended subscription, not active or trialing. All fixtures rolled back. These are database tests, not signup or billing API acceptance.

Exact candidate b1a5e5191c342d885d248519b64de72019a39bac: web 48480776496 success, iOS 48480776336 success, Android 48480776391 success.

Remaining: actual founder division assignment and authorization, authenticated onboarding, payments, live Copilot, physical device tests, production configuration and pilot acceptance. Preview quota and server credential remain blockers. No production changes.
