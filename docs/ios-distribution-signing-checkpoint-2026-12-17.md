# iOS distribution checkpoint — 2026-12-17

Candidate d42ede748a8119637094f4bba353fcc851c5153c; archive-only workflow commit 85921bd3969ea9fb70104f8bf01e94d5a4c804cc. [Run 50138182969](https://github.com/autointel-AI/Autointel-AI/actions/runs/50138182969), job 154603272857, artifact 17156051476 (expires December 31). All steps succeeded; Xcode 26.6, arm64 iPhoneOS archive, bundle com.autointel.ai, native version 1.0 (package 1.0.0), build 1, minimum iOS 15.0, automatic signing configuration, no explicit CODE_SIGN_ENTITLEMENTS path. Development backend only; unsigned archive is not a distribution artifact.

## Required before signed export

- Account holder confirms active Apple Developer membership, correct team and explicit App ID com.autointel.ai. Confirm capabilities and App Store Connect build-number availability; do not assume build 1 is unused.
- Use authorized Xcode automatic signing or a matching Apple Distribution certificate with private key and App Store Connect provisioning profile. Keep private keys in keychain or approved protected CI secrets, never Git or logs. Do not revoke existing certificates or accept agreements without approval.
- Build the approved candidate with intended backend configuration; verify bundle, version, build, team, signed entitlements, profile expiry and certificate match. Export locally without upload; verify codesign and IPA contents. Record sanitized metadata, exact source SHA and artifact digest. Do not publish or upload to TestFlight without specific approval.
- Native capabilities and actual device acceptance remain unverified. No signed IPA or Apple validation claimed.

Official reference: https://developer.apple.com/help/account/provisioning-profiles/create-an-app-store-provisioning-profile/

Private web/Android pilot remains independent: actual production backup/isolated restore, protected deployment, authenticated owner/customer/trial/AI and actual sandbox payment acceptance must pass before activation. No public launch or domain move.
