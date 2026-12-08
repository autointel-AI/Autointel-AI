# AutoIntel AI mobile app build

## Shared application
The existing React/Vite application is packaged with Capacitor so the web, iPhone and Android clients share the same application and backend. Native projects are generated in CI; they are not production releases and do not include signing credentials.

## Local setup
1. Install Node.js 20+ and the platform toolchain.
2. Run `npm install` (this repository does not yet commit a package lockfile, so dependency installation is not currently lockfile-reproducible).
3. Run `npm run build` and `npm test`.
4. For iOS, install Xcode and CocoaPods. If `ios/` does not exist, temporarily remove `@capacitor-mlkit/barcode-scanning` from `dependencies`, run `npx cap add ios`, restore the dependency, then run `npm install`.
5. Set the iOS deployment target in `ios/App/Podfile` to at least `15.5`.
6. Add `NSCameraUsageDescription` to `ios/App/App/Info.plist`: `AutoIntel uses the camera to scan vehicle VIN barcodes.`
7. Run `npm run cap:sync` and open the workspace with `npm run cap:open:ios`.
8. For Android, install Android Studio and Android SDK, run `npx cap add android` once, then `npm run cap:sync:android` and open with `npm run cap:open:android`.

## VIN scanning
- The native app uses the pinned Capacitor ML Kit scanner for Code 39 and Code 128 VIN labels.
- The plugin's Android ready-to-use scanner requires the Google Barcode Scanner module from Google Play Services. AutoIntel checks for module availability and asks the user to retry after installation if needed.
- Camera permission is requested only when a camera-based scan flow needs it. Android manifest must declare CAMERA if using the camera stream API; the Google Play Services ready-to-use scanner does not require that permission.
- iOS requires the camera usage description in Info.plist.
- The web app uses the browser Barcode Detection API where supported.
- Manual 17-character VIN entry remains available if camera permission is denied, the barcode is damaged, or browser scanning is unavailable.
- VIN decoding and history-provider results require their own backend/provider checks; scanning a barcode does not itself provide a vehicle-history report.

## CI validation
- `.github/workflows/ios-build.yml` builds the web app, runs tests, audits high-severity npm vulnerabilities, generates the Xcode workspace and compiles an iOS Simulator target.
- `.github/workflows/android-build.yml` builds the web app, runs tests, audits high-severity npm vulnerabilities, generates the Android project and compiles a debug APK.
- CI builds are unsigned test artifacts, not App Store or Play Store submissions.
- The repository does not currently commit a package lockfile. A lockfile and `npm ci` should be added before production release for fully reproducible dependency resolution.

## Release safeguards
- Use the development Supabase project and Stripe test credentials for device acceptance.
- Do not set `server.url` to production or add production secrets to the app bundle.
- Verify role and organization access on the server; never rely on a selected client-side workspace type.
- Test all five business workspaces, customer access, AI Copilot, payments in test mode, and sign-out/session expiry on physical iOS and Android devices.
- App Store and Play Store submission still require developer enrollment, signing, privacy disclosures, store assets, support URLs, review notes, and store review. Simulator/emulator builds do not satisfy these requirements.
