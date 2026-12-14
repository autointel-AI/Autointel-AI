# Copilot release verification

Candidate: `3b693a7725ee21b50bae24504cd99a384045422d`

- Web build, smoke tests, API TypeScript and 14 Edge Function type checks: passed, run 48478568446.
- iOS simulator build: passed, run 48478568487.
- Android debug build: passed, run 48478568454.
- Development database iseyjqytytbsdzshsqpz: synthetic rollback tests passed for own conversation access, same-company other employee conversation denial, cross-company conversation/message denial, removed membership conversation denial, authenticated user message insert, assistant forgery denial, and trusted service-role assistant insert with authorized employee read.

Not verified: deployed backend configuration, real model response, physical device acceptance, full role/branch workflow acceptance, production configuration and rollback, pilot sign-off. Database simulations are not live API tests. Production unchanged. Release not approved.
