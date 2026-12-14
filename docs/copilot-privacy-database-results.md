# Copilot database privacy acceptance

Development project: iseyjqytytbsdzshsqpz. Candidate: 0b0f63ff16a25a849f8eb538a8cc67c426074f8a.

Verified synthetic transaction tests: own message access; same-organization other employee message denial (fixture existence asserted); removed membership message denial after own access positive control; cross-organization conversation and message denial; authenticated internal assistant-role insert denial; service-role assistant insert and employee read. All synthetic transactions rolled back.

Effective privileges: anon AI conversation/message/usage table access revoked; authenticated destructive grants revoked. Authenticated usage INSERT remains enabled pending server writer cutover.

Latest web workflow 48480599259 passed. Android 48480599301 and iOS 48480599253 still running at recording time.

Not verified: deployed API behavior, concurrent usage allowance, provider model responses, physical device acceptance. Preview deployment daily quota and server credential remain blockers. No production changes or release approval.
