# LendLedger for Android

The Android app is the LendLedger web app packaged as a **Trusted Web Activity (TWA)**. It opens https://varathana.github.io/LendLedger/ full screen in Chrome's engine, so it has every web feature (Google/email sign-in, cloud sync, multi-currency, top-ups, limits) and updates automatically whenever you push to GitHub Pages. No Android Studio or SDK is needed: PWABuilder builds the package in the cloud.

The site is already a PWA (`manifest.webmanifest`, `sw.js`, `icons/`). After you push, you can also just open the page in Chrome on Android and choose **Install app**.

## 1. Push the PWA files

Push `index.html`, `manifest.webmanifest`, `sw.js` and the `icons/` folder to `varathana/LendLedger` (GitHub Pages). Then check https://varathana.github.io/LendLedger/manifest.webmanifest loads in a browser.

## 2. Build the Android package

1. Go to https://www.pwabuilder.com and enter `https://varathana.github.io/LendLedger/`. The manifest and service worker checks should pass.
2. Choose **Package for stores → Android**.
3. Settings to use:
   - **Package ID:** `io.github.varathana.lendledger` (permanent once published)
   - **App name:** LendLedger, **Version:** 1 / 1.0.0
   - **Signing key:** *New*. **Download the zip and keep the `.keystore` file and passwords safe.** If you lose them you cannot update the app.
4. Download the zip. It contains:
   - `*.apk` for installing on your own phone,
   - `*.aab` for Google Play,
   - `assetlinks.json` with your signing key's SHA-256 fingerprint,
   - the signing key and a readme.

## 3. Remove the browser address bar (Digital Asset Links)

Without this step the app still works but shows a Chrome URL bar. Android looks for the file at the **root of the domain**, not under `/LendLedger/`:

`https://varathana.github.io/.well-known/assetlinks.json`

1. Create a GitHub repo named exactly `varathana.github.io` (public) and enable Pages from `main`.
2. Add an empty file `.nojekyll` (otherwise Pages hides the `.well-known` folder).
3. Add `.well-known/assetlinks.json` from the PWABuilder zip.
4. Open that URL in a browser to confirm it loads. Uninstall and reinstall the app on the phone to retest.

If you publish to Google Play with **Play App Signing** (the default), Google re-signs the app. Copy the **SHA-256 certificate fingerprint** from Play Console → *Setup → App signing* and add it to the `sha256_cert_fingerprints` list in `assetlinks.json` as well.

## 4. Install on your phone (test)

The signed APK is stored in this repo at `downloads/LendLedger.apk`, and the web app links to it (Backup tab, and under the sign-in form). On the phone, download https://varathana.github.io/LendLedger/downloads/LendLedger.apk, open it and allow "install unknown apps". Sign in with Google and check that loans load. The signing key (`signing.keystore`, `signing-key-info.txt`) is never stored in the repo; `.gitignore` blocks it. `android/assetlinks.json` is a copy of the file that must be hosted at the domain root (step 3). When you rebuild the package, replace `downloads/LendLedger.apk`.

## 5. Publish on Google Play

1. Create a Google Play developer account (one-time US$25): https://play.google.com/console
2. **Create app** → upload the `.aab` to a testing track first. New personal accounts must run a closed test with at least 12 testers for 14 days before production access.
3. Fill in the store listing: short and full description, 512×512 icon (`icons/icon-512.png`), a 1024×500 feature graphic, and at least 2 phone screenshots.
4. Complete **App content**: a privacy policy URL (the app stores names, amounts and Google/email account data in Supabase), Data safety form, content rating, and target audience (not for children). Declare it is not a financial-services lender; it only records loans between people.
5. Submit for review.

## Updating

Web changes go live for Android users as soon as GitHub Pages redeploys. Only rebuild the package if you change the package settings, icon or app name. Increase the version code each time you upload a new `.aab`, and always sign with the same keystore.
