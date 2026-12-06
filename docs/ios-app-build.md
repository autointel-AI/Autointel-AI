# AutoIntel AI iPhone build

## Current approach
The existing React/Vite application is packaged with Capacitor so the web and iPhone clients share the same application and backend. The native iOS project is generated on a macOS runner; this repository intentionally does not commit generated Xcode project files until the first reproducible native build is verified.

## Local macOS build
1. Install Node.js 20+ and Xcode (current App Store-supported version).
2. Run `npm ci`.
3. Run `npm run build`.
4. Run `npx cap add ios` once if the `ios/` directory does not exist.
5. Run `npm run cap:sync`.
6. Run `npm run cap:open:ios`, select a signing team, and run on a physical iPhone.

## Camera permission
Before enabling VIN camera scanning in a signed device build, add clear camera and photo-library purpose strings to `ios/App/App/Info.plist`, matching the actual feature behavior. Keep manual VIN entry available when camera permission is denied. Request camera permission only when the user starts scanning.

## Release safeguards
- Use the development Supabase project and Stripe test credentials for device acceptance.
- Do not set `server.url` to production or add production secrets to the app bundle.
- Verify role and organization access on the server; never rely on a selected client-side workspace type.
- Test all five business workspaces, customer access, AI Copilot, payments in test mode, and sign-out/session expiry on a physical device.
- App Store submission still requires Apple Developer enrollment, app privacy disclosures, screenshots, support URL, review notes, signing, and Apple's review. No enrollment or paid service is initiated by this repository change.


CI builds must use `ios/App/App.xcworkspace` after `npx cap sync ios`, because CocoaPods supplies the Capacitor native modules through the workspace. Building the `.xcodeproj` directly omits those pods.
