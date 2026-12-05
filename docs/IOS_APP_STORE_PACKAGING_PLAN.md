# AutoIntel AI — iOS App Store packaging plan

Last reviewed: 2026-12-05
Current delivery: Vite + React web application
Native iOS status: NOT BUILT

## Recommended packaging path

Use Capacitor to package the existing React application as an iOS app after the web release candidate is stable. Keep the web app and iOS shell on the same tested feature set, but maintain separate release versioning and signing.

Do not create or submit a native binary until the staging authentication, business workspaces, customer portal, and payment behavior are verified.

## Work required

### 1. Prepare the web application
- [ ] Confirm production-independent staging API configuration and environment separation.
- [ ] Verify responsive layouts on current iPhone screen sizes and Safari.
- [ ] Confirm sign-in, email confirmation, password reset, session expiry, and sign-out work inside an iOS web view.
- [ ] Test file/photo upload, camera permission flow, VIN scanning fallback, PDF viewing/sharing, and external provider handoffs.
- [ ] Add a safe offline/unavailable state; do not imply provider or payment operations succeeded when offline.
- [ ] Confirm deep links and authentication return URLs work with the future app scheme/universal links.

### 2. Add the native iOS shell
- [ ] Add Capacitor dependencies and configuration on a dedicated implementation commit.
- [ ] Select and confirm the permanent reverse-DNS bundle identifier.
- [ ] Generate and review the iOS project in Xcode on macOS.
- [ ] Configure app display name, version/build number, launch screen, status bar, icons, and supported orientations.
- [ ] Add only the native permissions actually used (camera/photo library, location, notifications); include purpose strings.
- [ ] Test secure token/session storage and app lifecycle behavior.
- [ ] Verify that external links, downloads, PDF files, and payment checkout open in supported secure contexts.
- [ ] Build signed archive and validate it with Xcode Organizer.

### 3. Apple account and App Store Connect
- [ ] Confirm Apple Developer Program membership and account holder access.
- [ ] Create the App Store Connect app record with the approved bundle ID.
- [ ] Configure signing team, distribution certificate, and provisioning profile.
- [ ] Add privacy policy URL, support URL, marketing URL, contact details, category, age rating, and copyright.
- [ ] Complete App Privacy disclosures for account identifiers, contact information, diagnostics, usage data, photos/files, and any third-party SDK data actually collected.
- [ ] Provide reviewer notes and a working review account with safe sample data.
- [ ] Explain account creation and account deletion flows; implement in-app account deletion if required for the final account model.
- [ ] Confirm subscriptions and digital purchases comply with Apple's applicable payment rules before enabling any in-app digital purchase flow.

### 4. Store assets
- [ ] Final app icon (1024 × 1024; no transparency or rounded-corner mask baked in).
- [ ] iPhone screenshots showing real, tested screens: sign-in, VIN scan, dealer dashboard, body-shop workflow, mechanic workspace, rental workspace, towing dispatch, customer portal.
- [ ] App name: AutoIntel AI (subject to App Store availability).
- [ ] Subtitle, promotional text, full description, keywords, and support contact.
- [ ] Preview video only after real app screens are stable.
- [ ] All screenshots and claims must match shipped behavior; do not advertise unapproved CARFAX/AutoCheck/NMVTIS data, live payments, or an automatic 30-day trial until those paths are verified.

### 5. TestFlight and release
- [ ] Upload the first signed build to App Store Connect.
- [ ] Run TestFlight internal testing on physical iPhones.
- [ ] Test all five business workspaces and customer portal using separate staging accounts.
- [ ] Test login, logout, password reset, uploads, camera, PDF, deep links, offline states, accessibility, and crash recovery.
- [ ] Resolve App Store validation warnings and review feedback.
- [ ] Submit for App Review only after explicit release approval.

## Current blockers

- The repository currently declares Vite/React and has no Capacitor package, Xcode project, native bundle ID, signing configuration, or App Store Connect record.
- There is no confirmed Apple Developer account/team or App Store Connect access in the connected tools.
- The exact release-candidate Vercel preview is unavailable for the current branch head due to deployment checks/rate-limit failures.
- Customer signup does not yet create and activate a verified organization subscription/trial journey.
- App Store privacy answers and reviewer credentials must be based on final data flows, not assumptions.

## Safety

This document is preparation only. It does not create an Apple app record, sign or upload a binary, incur Apple fees, submit an app, or publish a release. Production remains untouched.
