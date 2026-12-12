# Financial adjustment acceptance — 2026-12-10

Development only. Candidate b0be29037bbcf5687af4be3343f5fac568f2ddcf. Web workflow 48486466238 passed; iOS 48486466151 and Android 48486466275 in progress at recording.

## Verified database tests
- $100 invoice with $20 applied credit: authenticated owner payment $80 accepted, additional $1 rejected, total preserved.
- $100 payment with simulated $40 applied reversal: replacement $40 accepted, additional $1 rejected, original payment preserved.
- $100 payment with applied reversals $40 and $60: additional $1 reversal rejected, request remained pending.
- Applied $20 credit note: amount update, deletion, and status rollback rejected; original record preserved.

All successful synthetic tests rolled back. Applied adjustment transitions were simulated using privileged database operations, not an application approval endpoint or actual refund.

## Remaining gates
- Authorized adjustment approval, immutable ledger offsets and provider refund reconciliation.
- Stable idempotency keys and duplicate request handling, including repeated partial reversals below the payment cap.
- Concurrent payment/adjustment transaction testing and document-level locking across both paths.
- Cross-document reversal rejection acceptance test; new foreign key validated on existing data.
- Stripe sandbox, actual UI, mobile devices, currency handling (existing ledger uses USD).
- Security advisor: no warnings/errors, one informational RLS notice for intentionally restricted organization_trial_claims.

No production changes or real money movement. Not a production approval.
