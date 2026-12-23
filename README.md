<div align="center">

# MadeByHands

**A marketplace that connects buyers with independent artisans and their handmade work.**

Flutter (Android · iOS · Web) &nbsp;·&nbsp; Firebase &nbsp;·&nbsp; Razorpay &nbsp;·&nbsp; Vercel

<img src="docs/screenshots/hero.png" alt="MadeByHands buyer app: home, shop, product details and cart" width="100%">

</div>

---

## What it does

MadeByHands has three roles in one app. Which screen a user lands on depends on
their role.

| Role | What they can do |
| --- | --- |
| **Buyer** | Browse and search products, visit creator stores, save favourites, customise items, pay with Razorpay, track and reorder orders, download invoices, leave reviews, raise support tickets and manage addresses. |
| **Creator** | Set up a studio and get verified, list products (photos, options, stock, publish or hide), accept or reject orders, ship them with a Tracking ID and packing photos, see earnings and manage payout details. |
| **Admin** | Verify creators, approve products, manage orders and refunds, users, categories and support, write stories, send announcements, and see visitors and carts left behind. Super admins also record payouts, set platform fees, manage admin roles and read the activity log. |

Buyers and creators can use both roles with one account, and can pause
(deactivate) or delete it. Neither is possible while an order is in progress.

**Help is built in.** Each role gets a short tour on first use, creators get a
setup checklist, and "How to use the app" has picture guides with a "Take me
there" button.

**It fits every screen.** The same app runs on phones, tablets, laptops and
large monitors. In a laptop browser it turns into a full website, with its own
shop, product pages and creator studio, and admins get a side menu.

## Screenshots

All screenshots use sample data.

### Phone

<table>
  <tr>
    <td align="center"><img src="docs/screenshots/home.png" width="200" alt="Home"><br><sub><b>Home</b></sub></td>
    <td align="center"><img src="docs/screenshots/categories.png" width="200" alt="Categories"><br><sub><b>Categories</b></sub></td>
    <td align="center"><img src="docs/screenshots/shop.png" width="200" alt="Shop"><br><sub><b>Shop</b></sub></td>
    <td align="center"><img src="docs/screenshots/product.png" width="200" alt="Product details"><br><sub><b>Product details</b></sub></td>
  </tr>
  <tr>
    <td align="center"><img src="docs/screenshots/wishlist.png" width="200" alt="Wishlist"><br><sub><b>Wishlist</b></sub></td>
    <td align="center"><img src="docs/screenshots/cart.png" width="200" alt="Cart"><br><sub><b>Cart</b></sub></td>
    <td align="center"><img src="docs/screenshots/account.png" width="200" alt="Account"><br><sub><b>Account</b></sub></td>
    <td></td>
  </tr>
</table>

### Laptop

Home, product page, creator studio and admin overview.

<img src="docs/screenshots/laptop.png" width="100%" alt="Home, product page, creator studio and admin overview on a laptop">

### Built-in help and the creator side

<img src="docs/screenshots/help.png" width="100%" alt="Help page, a picture guide, the creator setup checklist and creator orders">

## How it is built

The repository holds two deployables that share one Firestore database.

```
lib/                  Flutter client (Android, iOS, web)
  core/               theme, constants, shared widgets and services (payments, push, invoices)
  features/
    auth/             sign-in, role selection          (clean architecture)
    buyer/            storefront, cart, checkout        (repository per feature)
    creator/          onboarding, products, orders      (clean architecture)
    admin/            verification, finance, settings   (clean architecture)
    orders/           shared order status and fee rules
    stories/          facts and stories on the home screens
    guide/            first-time tour, tips and the help page
    support/          support tickets (buyers and creators)
api/ + server/        Vercel serverless functions (Node)
firestore.rules       security rules, deployed together with the API
storage.rules         Firebase Storage rules
docs/                 data schema and team notes
test/                 Flutter widget/unit tests and Node API tests
```

- **State management:** `flutter_bloc`, with `get_it` for dependency injection.
- **Data:** Cloud Firestore and Firebase Storage. Anything involving money is
  written only by the API through the Firebase Admin SDK.
- **Auth:** Firebase Authentication with Google sign-in.
- **Notifications:** Firebase Cloud Messaging, sent only by the API. A daily
  Vercel cron job reminds buyers about carts left behind.
- **Payments:** Razorpay. Web Checkout on the web build, the Razorpay Flutter
  SDK on Android and iOS.

### How a payment works

1. The app sends the cart lines (product ids and quantities, never prices) to
   `/api/create-order` with the user's Firebase ID token.
2. The server re-prices the cart from Firestore, adds the platform fee and
   creates the Razorpay order.
3. After checkout, the app calls `/api/finalize-payment`. The server verifies
   the signature, confirms the captured payment with Razorpay, then in one
   transaction reserves stock and writes one order per creator.
4. If anything fails after the payment is captured, the buyer is refunded
   automatically. Retrying a confirmation never creates a duplicate order.

Creators and admins reject orders through `/api/reject-order`, which restores
stock and refunds the buyer. Creators can reject only a new order; admins can
reject until it is dispatched. Payouts to creators are made by hand and then
recorded in the admin panel; the app does not transfer money.

### API endpoints

| Endpoint | What it does |
| --- | --- |
| `/api/create-order` | Prices the cart and creates the Razorpay order |
| `/api/finalize-payment` | Verifies the payment and writes the orders |
| `/api/reject-order` | Rejects an order, restores stock and refunds the buyer |
| `/api/send-push` | Sends one push notification |
| `/api/broadcast-push` | Sends an admin announcement to every phone |
| `/api/cart-reminders` | Daily cart reminder, called by Vercel Cron |
| `/api/purge-accounts` | Deletes accounts 30 days after their owners asked, called daily by Vercel Cron |
| `/api/suspend-user` | Disables or re-enables an account (admins) |
| `/api/address-lookup` | Fills in city and state from a PIN code or location |
| `/api/track-visit` | Counts visitors, with no personal data |
| `/api/share-preview` | Link previews for shared products and stores |

## Getting started

You need the Flutter SDK (Dart `^3.11.5`), Node 18 or newer, and access to the
Firebase project `madebyhands-77f87`.

```sh
flutter pub get
flutter analyze
flutter test

npm install
npm test            # API tests (no network or credentials needed)
```

`test/responsive_layout_test.dart` builds every main screen on six sizes, from a
small phone to a large monitor, and fails if anything overflows. Add new screens
to its list.

Firebase config files are kept out of version control, so a fresh clone will not
compile until you run `flutterfire configure` against the Firebase project.

```sh
flutter run                                         # full app
flutter run -t lib/features/buyer/buyer_preview.dart  # buyer UI with sample data, no Firebase
```

Web release build (this is what Vercel runs through `vercel-build.sh`):

```sh
flutter build web --release --no-tree-shake-icons --dart-define=GOOGLE_CLIENT_ID=$GOOGLE_CLIENT_ID
```

Deploy the security rules whenever the API or the data model changes:

```sh
firebase deploy --only firestore:rules
firebase deploy --only storage
```

## Configuration

**API (set as Vercel environment variables):**

| Variable | Purpose |
| --- | --- |
| `RAZORPAY_KEY_ID` | Razorpay API Key ID |
| `RAZORPAY_KEY_SECRET` | Razorpay API Key Secret (never sent to the client) |
| `FIREBASE_SERVICE_ACCOUNT_JSON` | Service account for project `madebyhands-77f87` |
| `PAYMENT_ALLOWED_ORIGINS` | Comma-separated list of web origins allowed to call the API |
| `CRON_SECRET` | Any long random string. Vercel Cron sends it to `/api/cart-reminders` and `/api/purge-accounts`; without it both stay closed |

**Client build (`--dart-define`):**

| Variable | Purpose |
| --- | --- |
| `PAYMENT_API_BASE_URL` | Deployed API address. Required for Android and iOS; the web build uses its own origin. |
| `GOOGLE_CLIENT_ID` | Google OAuth web client id for web sign-in |

Use Razorpay **test** credentials until checkout and payment verification have
been tried end to end. The Razorpay API keys come from Account & Settings →
API Keys; the `razorpay.me` payment handle is not an API credential.

The web build also needs CORS applied once on the Storage bucket so product
images load:

```sh
gcloud storage buckets update gs://madebyhands-77f87.firebasestorage.app --cors-file=storage-cors.json
```

## Documentation

- [`docs/firestore-schema.md`](docs/firestore-schema.md) is the shared data contract between the panels.
- [`docs/play-store-release.md`](docs/play-store-release.md) is the Google Play release guide.
- [`docs/buyer-firestore-schema.md`](docs/buyer-firestore-schema.md) is the buyer-facing contract.
- [`docs/daily-log.md`](docs/daily-log.md) records daily team changes and integration notes.
- [`CLAUDE.md`](CLAUDE.md) holds detailed architecture and convention notes for working in this codebase.

## Release checklist

Before publishing to Google Play or the App Store:

- [ ] Create the upload keystore and `android/key.properties` so release bundles are signed (`flutter build appbundle` refuses to run without it). Steps: [`docs/play-store-release.md`](docs/play-store-release.md).
- [ ] Change the iOS bundle ID from `com.example.madebyhands` to `shop.madebyhands.app` and register the iOS app in Firebase.
- [ ] Add the release keystore's SHA fingerprints (and Play App Signing's, once on Google Play) to the Android app in Firebase.
- [ ] Switch Razorpay from test to live keys and set `PAYMENT_API_BASE_URL` for the mobile builds.
