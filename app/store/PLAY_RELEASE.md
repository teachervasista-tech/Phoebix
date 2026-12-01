# Releasing Phoebix

How to build both releases, and what to enter in Google Play Console for the Android app.

## Windows

1. Raise `version:` in `pubspec.yaml` (for example `2.0.1+2`).
2. From `app\`, run `powershell -ExecutionPolicy Bypass -File tool\release_windows.ps1`. It runs the tests,
   builds the release, and makes `build\release\Phoebix-<version>\`, which holds:
   - the installer;
   - a portable zip;
   - `README.txt`;
   - `SHA256SUMS.txt`.
3. Try the installer on a clean Windows PC before sharing it. Check four things:
   - activation;
   - the first sign-in;
   - a bill printed on A4 and as an 80 mm receipt;
   - closing the window, which takes a backup.

The installer has the same app ID as the Python 1.x releases, so it upgrades them in place. Data in
`%LOCALAPPDATA%\Phoebix` is kept.

## Android

### Once

1. Make the upload key by running `tool\make_upload_key.ps1`. Back up the `.jks` file and its password.
2. Host `store/privacy-policy.html` at a public address, for example `https://<your site>/privacy`. Fill in the
   highlighted `[ ... ]` parts first.
3. Create the app in Play Console. Use the steps in [Play Console setup](#play-console-setup) below.

### Each release

1. Raise the build number after `+` in `pubspec.yaml`. Play refuses a number it has seen before.
2. Run `tool\release_android.ps1`. It makes `build\release\Phoebix-<version>-android\Phoebix-<version>+<n>.aab`.
3. Upload the `.aab` file to a testing track in Play Console, then promote it to production.

## Play Console setup

### Create the app

| Field | Value |
|---|---|
| App name | Phoebix Pharmacy |
| Default language | English (India) – en-IN |
| App or game | App |
| Free or paid | Free. The licence is sold with the Windows program, and phones are covered by it. There are no in-app purchases. |
| Package name | `com.vasttech.phoebix` (set by the first upload; it can never change) |

Turn on **Play App Signing** when you upload the first bundle. Google keeps the app-signing key, and your
`.jks` file is only the upload key.

### Store listing

- **Short description** (80 characters at most):
  > Billing, stock and GST for your pharmacy, on the shop PC's data over Wi-Fi.
- **Full description:**
  > Phoebix Pharmacy puts your pharmacy counter on your phone or tablet. It works with the Phoebix program on
  > your shop's Windows computer, which keeps all your data. Bills made on a phone appear on the PC at once.
  >
  > • New sale: search or scan medicines with the camera, sell by strip or loose tablets, apply discounts,
  > offers and loyalty points, attach a prescription, and take cash, UPI, card (PhonePe) or credit.
  > • GST invoices to print or share on WhatsApp as PDF.
  > • Stock by batch and expiry, with low-stock and near-expiry alerts.
  > • Purchases from distributors, returns, payments and balances.
  > • Customers, doctors, rewards and offers.
  > • Sales, GST, profit and stock reports, with shift cash counts.
  >
  > Each staff member signs in with their own account. The phone talks only to your shop PC, over an
  > encrypted connection on your Wi-Fi.
  >
  > Needs the Phoebix program for Windows on the shop PC. Pair the phone from Settings → Phones & tablets.
- **App icon:** `store/play-icon-512.png`
- **Feature graphic:** `store/play-feature-graphic.png`
- **Phone screenshots:** at least 2, from 1080 × 1920 to 1080 × 2400. Take them from a real phone paired with
  the demo shop. To run the demo shop, use `flutter run -d windows --dart-define=PHOEBIX_DEMO=true` on a test
  PC. Good screens: New Sale with a bill, the invoice, Inventory, Dashboard.
- **Tablet screenshots** (7-inch and 10-inch) are optional but help: the tablet shows the desktop layout.
- **Category:** Business. **Tags:** point of sale, inventory, billing.
- **Contact email:** your support address. **Website:** optional.

### App content

These are Play Console → Policy → App content.

- **Privacy policy:** the hosted address from Android step 2.
- **App access:** "All or some functionality is restricted". Reviewers can't reach a shop PC, so give them
  one of these:
  - a short video of pairing and billing;
  - instructions for a demo PC you keep online.

  Without one of these, review may stop at the pairing screen. Write something like: "The app needs the
  Phoebix Windows program on the same Wi-Fi. A video of the full flow is at <link>."
- **Ads:** No ads.
- **Content rating:** fill in the questionnaire as a business or productivity app with no user-generated
  public content. The likely result is Everyone or 3+.
- **Target audience:** 18 and over, because the app is for pharmacy staff.
- **News app:** No. **COVID-19 contact tracing:** No. **Government app:** No.
- **Financial features:** no loans, banking or crypto. The shop PC creates the PhonePe order; the app only
  opens PhonePe's payment page in the browser.
- **Health apps declaration:** if Play asks, describe it as a pharmacy business tool for staff, not a health
  service for patients. It can attach prescription images to bills.

### Data safety

These are recommended answers. **You are responsible for the final answers**, so read the reasoning before
submitting.

The Android app sends data only to the shop's own PC. That PC is run by the pharmacy, not by you or any third
party. Google counts data as "collected" when it leaves the device for the developer or a third party. There
are two ways to answer:

- **Narrow:** the shop's PC is the user's own system, so nothing is collected.
- **Broad and safer:** declare what staff enter, because it leaves the phone.

I recommend the broad answers, since reviewers sometimes reject the narrow one.

| Question | Answer |
|---|---|
| Does the app collect or share any of the required user data types? | Yes (broad reading) |
| Is all collected data encrypted in transit? | Yes (TLS to the shop PC) |
| Can users request deletion? | Data is deleted on the pharmacy's PC by the pharmacy. Answer "No" to a deletion request mechanism, and explain in the privacy policy (already done). |
| **Personal info:** name, phone number, email, address | Collected. Not shared. Purpose: App functionality. Optional: name and phone are needed for loyalty customers; walk-in bills need none. |
| **Health info** (prescriptions attached to bills) | Collected. Not shared. Purpose: App functionality. Optional. |
| **Financial info:** purchase history (bills) | Collected. Not shared. Purpose: App functionality. |
| **App activity, location, contacts, photos library, device IDs, analytics** | Not collected. Camera frames are processed on the device for barcodes and never stored or sent. |
| Shared with third parties? | No. PhonePe and Keygen are contacted by the Windows PC, not by the app. |

### Testing before production

- **New personal developer account:** Google requires a **closed test with at least 12 testers for 14 days in
  a row** before you can apply for production. Add the pharmacy staff and friends as testers by email list
  and keep them opted in for the whole time.
- **Organisation account** (it needs a D-U-N-S number): this rule does not apply. You can go from internal
  testing straight to production.
- Read the **pre-launch report** after each upload. It runs the app on Google's test phones. Expect it to stop
  at the pairing screen; look for crashes, not coverage.

### Android version

`targetSdk` is pinned to 36 (Android 16) in `android/app/build.gradle.kts`. Play raises the minimum target
level every year, around August. Before raising it:
- check what newer Android versions require to reach other devices on the local network;
- test pairing again.
