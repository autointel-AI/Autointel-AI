# AutoIntel AI mobile device acceptance matrix

This checklist is a release gate for physical iOS and Android devices. A simulator/emulator build is necessary but not sufficient.

| Area | iOS physical device | Android physical device | Evidence required |
| --- | --- | --- | --- |
| Install, launch, upgrade | Pending | Pending | Device model, OS version, build number, screenshots |
| Signup, login, logout | Pending | Pending | Dedicated test identity and auth result |
| Password recovery/session expiry | Pending | Pending | Reset email receipt and expired-session result |
| Workspace chooser and switching | Pending | Pending | Two or more memberships; no stale prior-company data |
| Dealer workflows | Pending | Pending | VIN, inventory, appraisal, sale |
| Body shop workflows | Pending | Pending | Damage photos, estimate, parts, invoice |
| Mechanic workflows | Pending | Pending | Appointment, repair order, estimate, parts |
| Rental workflows | Pending | Pending | Availability, contract, return, payment test mode |
| Towing workflows | Pending | Pending | Dispatch, driver, truck, job lifecycle |
| Fleet workflows | Pending | Pending | Vehicle, maintenance and branch scope |
| Customer portal | Pending | Pending | Customer can access only their own records |
| Employee roles and permissions | Pending | Pending | Owner/admin/manager/staff permission matrix |
| AI Copilot | Pending | Pending | Authenticated response and action approval |
| VIN camera scan | Pending | Pending | Known Code 39/Code 128 VIN barcode |
| Manual VIN fallback | Pending | Pending | Valid and invalid VIN cases |
| Language preference | Pending | Pending | Per-user language persists across devices; organization currency/tax unchanged |
| Payments | Pending | Pending | Stripe test checkout, webhook, portal, refund |
| Push/email notifications | Pending | Pending | Delivery evidence and opt-out handling |

## Rules
- Run only against the designated development Supabase project and Stripe test credentials.
- Use synthetic test data and dedicated test identities; never use customer production records.
- Record pass/fail, device, OS, app build, test identity role, and evidence for every row.
- Any failed test is a release blocker until corrected and re-tested.
- CARFAX, AutoCheck, NMVTIS and RepairLink are not passed by opening an external sign-in page; require vendor-authorized sandbox credentials and a successful approved handshake/data operation.
- A debug APK or unsigned Xcode build is not a store-ready release.
