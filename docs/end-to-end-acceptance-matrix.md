# End-to-end acceptance matrix

Run only against isolated staging with synthetic users and Stripe test mode. Record candidate SHA, environment, timestamp, actor, expected/actual result and evidence for each case. All cases initially NOT RUN; build success is not acceptance.

| ID | Scenario | Expected result |
|---|---|---|
| E01 | Register new owner, verify email, choose business and create workspace | Correct dashboard and one 30-day trial |
| E02 | Create second workspace and switch | Same trial expiry; no stale data |
| E03 | Invite technician; attempt cross-company access and admin actions | Unauthorized reads/writes denied |
| E04 | Authorized Prestige founder signs in | Permanent entitlement; no checkout; unrelated tenant denied |
| E05 | Scan VIN on physical iOS and Android; decode and save | Correct vehicle; invalid VIN handled |
| E06 | Dealer inventory create, edit and publish preview | Correct tenant inventory and status |
| E07 | Body shop estimate, parts, repair order and invoice | Correct totals, permissions and PDF |
| E08 | Rental checkout/return and GPS setup | Correct rental status; unconnected GPS clearly labeled |
| E09 | Towing dispatch and finance workspace | Correct role-specific navigation and persistence |
| E10 | Copilot on each business dashboard and command center | Authenticated response, scoped data, safe action confirmation |
| E11 | Customer progress link, approval, expiration and revocation | Only permitted data; expired/revoked access denied |
| E12 | Stripe sandbox checkout, duplicate/concurrent webhook and receipt | One payment, correct balance and receipt |
| E13 | Expired trial and founder bypass | Correct access gates; no accidental billing |
| E14 | Auction Center and external provider unavailable states | No crashes or false live integration claims |
| E15 | Clean database replay, compare definitions, restore drill | All checks pass; documented rollback |
| E16 | Protected preview desktop/mobile, sign out/in and error recovery | Exact candidate loads and sessions recover |

Production decision remains NO-GO until all applicable scenarios have evidence, any exclusions are explicitly documented and release authority approves deployment. No live payment or production mutation during acceptance.
