# AutoIntel AI Android build and acceptance

## Build
The Android app is a Capacitor wrapper around the shared React/Vite application and the same Supabase backend. CI uses Node 20 and Java 21, generates the Android project, syncs Capacitor plugins, and compiles an unsigned debug APK.

Run locally:
1. Install Node.js 20+, Android Studio, Android SDK Platform Tools, and JDK 21.
2. Run `npm install`, `npm run build`, and `npm test`.
3. Run `npx cap add android` once, then `npm run cap:sync:android`.
4. Open Android Studio with `npm run cap:open:android` or build with `cd android && ./gradlew assembleDebug`.

## VIN scanner
- The native ready-to-use ML Kit scanner is supported on Android and iOS.
- Android checks whether the Google Barcode Scanner module is installed. If it is missing, AutoIntel starts the Google Play Services installation and asks the user to retry when installation finishes.
- Android may reclaim the app process while the scanner UI is open; the manual 17-character VIN field remains available as a fallback.
- Do not claim a successful VIN scan until tested on a physical Android device with a known VIN barcode.

## Release gate
The CI debug APK is not a signed release artifact. Before Play Store release, verify camera and manual VIN entry, login/session expiry, all workspace roles, customer access, Copilot, and Stripe test mode on physical Android devices. Configure signing, privacy disclosures, store listing, support URL, screenshots, and Play review separately. No production deployment or store submission is performed by this workflow.
