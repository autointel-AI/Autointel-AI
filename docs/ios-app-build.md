# AutoIntel AI iPhone build

## Current approach
The existing React/Vite application is packaged with Capacitor so the web and iPhone clients share the same application and backend. The native iOS project is generated on a macOS runner; this repository intentionally does not commit generated Xcode project files until the first reproducible native build is verified.

## Local macOS build
1. Install Node.js 20+ and Xcode (current App Store-supported version).
2. Run `npm install` (this repository does not currently commit a package lockfile).
3. Run `npm run build`.
4. If `ios/` does not exist, temporarily remove `@capacitor-mlkit/barcode-scanning` from `dependencies` in `package.json`, run `npx cap add ios`, then restore the dependency and run `npm install`. Capacitor's add command performs an immediate sync, so the plugin must be added only after the native project has its iOS deployment target configured.
5. Set the iOS deployment target in `ios/App/Podfile` to `15.5` or later.
6. Add `NSCameraUsageDescription` to `ios/App/App/Info.plist` with the value: `AutoIntel uses the camera to scan vehicle VIN barcodes.`
7. Run `npm run cap:sync`.
8. Run `npm run cap:open:ios`, select a signing team, and run on a physical iPhone.

## VIN scanning
- The native iPhone app uses the pinned Capacitor ML Kit barcode scanner for Code 39 and Code 128 VIN labels. Version 7.0.0 is pinned for the current Capacitor 7 runtime; upgrade Capacitor and this plugin together before adopting the actively maintained plugin major.
- Camera access is requested only after the user taps Open camera scanner.
- The web app uses the browser Barcode Detection API where supported.
- Manual 17-character VIN entry remains available if camera permission is denied, the barcode is damaged, or browser scanning is unavailable.
- VIN decoding and history-provider results still require their own backend/provider checks; scanning a barcode does not itself provide a vehicle-history report.

## Release safeguards
- Use the development Supabase project and Stripe test credentials for device acceptance.
- Do not set `server.url` to production or add production secrets to the app bundle.
- Verify role and organization access on the server; never rely on a selected client-side workspace type.
- Test all five business workspaces, customer access, AI Copilot, payments in test mode, and sign-out/session expiry on a physical device.
- App Store submission still requires Apple Developer enrollment, app privacy disclosures, screenshots, support URL, review notes, signing, and Apple's review. No enrollment or paid service is initiated by this repository change.

CI builds must use `ios/App/App.xcworkspace` after `npx cap sync ios`, because CocoaPods supplies the Capacitor native modules through the workspace. Building the `.xcodeproj` directly omits those pods.
