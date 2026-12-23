# Publishing MadeByHands to Google Play

Everything the code needs is in place; the steps below are the ones only you
can do (they involve your Google accounts and secrets).

## 1. Create the upload keystore (once)

```sh
keytool -genkey -v -keystore android/upload-keystore.jks -keyalg RSA -keysize 2048 -validity 10000 -alias upload
```

Keep `upload-keystore.jks` and its passwords somewhere safe (a password
manager plus an offline copy). **Losing it means going through Google's upload
key reset.** Never commit it; `.gitignore` already excludes `*.jks` and
`key.properties`.

Copy `android/key.properties.example` to `android/key.properties` and fill in
the passwords. `flutter build appbundle` stops with an explanation if this file
is missing, so a debug-signed bundle can't be built by accident.

## 2. Register the keystore with Firebase

```sh
keytool -list -v -keystore android/upload-keystore.jks -alias upload
```

Add the SHA-1 and SHA-256 to the Android app (`shop.madebyhands.app`) in the
Firebase console, then download the new `google-services.json` into
`android/app/`. After the first upload, also add the **App signing key**
SHA-1/SHA-256 shown under *Play Console → Setup → App signing*; Google Sign-In
fails in the store build without it.

## 3. Build

On Windows, `tool\release_android.ps1` does it all (it also writes
`key.properties` the first time):

```sh
powershell -ExecutionPolicy Bypass -File tool\release_android.ps1
```

Anywhere else: `flutter build appbundle --release`. The build needs Java 17 or
21; choose it with `flutter config --jdk-dir "<folder>"`.

The bundle is `build/app/outputs/bundle/release/app-release.aab`. The payment
API address defaults to `https://www.madebyhands.shop`, so no `--dart-define`
is needed. Bump `version:` in `pubspec.yaml` (`1.0.0+2`, …) for every upload;
the number after `+` must increase each time.

## 4. Deploy the backend first

- `firebase deploy --only firestore:rules,storage`
- Redeploy the Vercel project so `/api/send-push`, `/api/broadcast-push` and
  `/api/track-visit` exist (the service account already used for payments is
  enough; it also needs the *Firebase Cloud Messaging API (V1)* enabled in the
  Google Cloud project — it is on by default for new projects).
- Set `CRON_SECRET` in Vercel (any long random text) so the daily cart reminder
  at `/api/cart-reminders` can run, and deploy `firebase deploy --only
  firestore:rules` for the new `cart_snapshots` rules.
- Switch Razorpay to live keys in Vercel when you are ready to take real money.

## 5. Play Console

- **Store text, pictures and form answers**: `docs/play-store/listing.md`.
- **Terms and privacy**: both are filled in (`lib/core/legal/`). Change the
  version together with the text; section 19.2 of the terms asks for 15 days'
  notice of changes that affect money, listings or rights.
- **Data safety**: the app collects name, email, phone, address and photos
  (account and orders), identity documents and payout details (creators),
  purchase history, a short cart summary (item count, one item name, last-seen time) used for one reminder push and abandoned-cart counts, wishlist, device push token, an anonymous random install id (visit
  counts), and **precise location** — used only when the buyer taps "Use my
  current location" to fill an address, not stored, not shared for ads.
  Declare it as collected for "App functionality", optional. Data is
  encrypted in transit; users can delete their account in the app. State
  that payments are handled by Razorpay.
- **Privacy policy URL**: `https://www.madebyhands.shop/privacy`
- **Account deletion URL** (Data safety form):
  `https://www.madebyhands.shop/delete-account`. It promises deletion within 30
  days of an email request, so someone must watch the contact inbox.
- **User-generated content**: reviews, products and stores can be reported and
  people can be blocked; reports arrive in Admin → Reports.
- **App access**: sign-in is Google only, so give the reviewers a test Google
  account.
- **Content rating** questionnaire, **target audience** (18+ is simplest, the
  app takes payments), **ads**: none.
- Store listing: the icon, feature graphic and first two screenshots are in
  `docs/play-store/`. Google refuses screenshots that are more than twice as
  tall as they are wide.
- New personal developer accounts must run a closed test with 12+ testers for
  14 days before applying for production access.

## 6. iOS (later)

The iOS bundle id is still `com.example.madebyhands`. Change it to
`shop.madebyhands.app`, register the iOS app in Firebase and replace
`GoogleService-Info.plist`; push on iOS also needs an APNs key uploaded in
Firebase.
