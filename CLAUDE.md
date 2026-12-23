# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## Project shape

MadeByHands is a handmade-goods marketplace. One repo holds **two deployables**:

1. **Flutter client** (`lib/`, `pubspec.yaml`) — Android, iOS, and web.
2. **Vercel Node serverless API** (`api/` + `server/`, `package.json`) — CommonJS `module.exports = async (req, res) => {}` handlers. Its dependencies (`razorpay`, `firebase-admin`) are tracked in `package.json`, entirely separate from pubspec.

Firestore is the shared database. The client reads it directly; anything financial is written only by the API through the Firebase Admin SDK.

## Commands

```sh
flutter pub get
flutter analyze
flutter test
flutter test test/platform_fee_calculator_test.dart            # single file
flutter test --plain-name "applies flat and percentage fees"   # single test
flutter run
flutter run -t lib/features/buyer/buyer_preview.dart           # buyer UI, no Firebase
firebase deploy --only firestore:rules
```

Web/production build (what Vercel runs via `vercel-build.sh`):

```sh
flutter build web --release --no-tree-shake-icons --dart-define=GOOGLE_CLIENT_ID=$GOOGLE_CLIENT_ID
```

Toolchain notes:

- On Windows, `flutter analyze` and `flutter run` need Developer Mode enabled (plugin builds require symlink support) or they abort with "Building with plugins requires symlink support".
- `flutter analyze` runs an implicit pub step that may rewrite `analysis_options.yaml` (adding an `analyzer.exclude` block) and `pubspec.lock`. Check `git status` afterwards and revert if you did not intend those changes.
- `lib/firebase_options.dart`, `android/app/google-services.json`, and the iOS/macOS plist equivalents are **gitignored**. A fresh clone will not compile until `flutterfire configure` is run against Firebase project `madebyhands-77f87`.
- Android `applicationId` is `shop.madebyhands.app` (iOS bundle ID still `com.example.madebyhands`, pending).

## Client architecture

### Routing lives in `main.dart`

There is no route table or router package. `lib/main.dart` renders a `BlocConsumer<AuthBloc, AuthState>` and switches on the sealed auth state, then on `UserEntity.isAdminOrManager` / `isCreator` to pick the root widget: `AdminDashboardPage`, `CreatorFlowWrapper`, or `BuyerDashboardPage` (suspended users get a blocking screen). On sign-out the listener pops pushed routes and dispatches `BuyerSessionEnded` / `CreatorSessionEnded` so the lazy-singleton blocs drop the previous user's data. Navigation inside each panel is `Navigator.push` plus a nav index. Changing top-level entry conditions means editing `main.dart`.

Roles: `buyer`, `creator` (`seller` is tolerated as an alias), `manager`, `super_admin`. Legacy `admin` counts as a manager unless the email is on the hardcoded super-admin allowlist (kept in sync between `UserEntity.presetSuperAdminEmails` and `firestore.rules`). Managers run operations; finance, platform fees and roles are super-admin only.

### Two repository conventions coexist — match the feature you are in

- **`auth`, `creator`, `admin`** — full clean-architecture stack: `domain/repositories/` interface, `data/datasources/` (Firestore/Storage calls), `data/repositories/` impl. Returns `Either<Failure, T>` (fpdart).
- **`buyer`, `support`** — a single `data/firestore_*_repository.dart` implements the domain interface directly, with no datasource layer. Returns bare `Stream`/`Future` and **throws** on error instead of returning `Failure`.
- **`orders`** holds only shared domain code: `OrderStatus` (status normalisation) and the fee calculator. Orders are read by each panel's own repository.

There are no use cases; blocs call repositories directly.

`CreatorBloc` holds only the creator's profile session plus the outcome of the latest write (`CreatorAction` + `actionId`), so a product or order write never replaces the dashboard. Lists (products, orders, notifications) are streamed straight from `CreatorRepository.watch*` by the views; each widget keeps its own stream in `State` (Firestore streams are broadcast without replay, so never share one stream between two `StreamBuilder`s).

### Dependency injection

`get_it` via `serviceLocator` in `lib/init_dependencies.dart`, with a `_initX()` function per feature. Blocs are lazy singletons; auth/creator/admin datasources and repositories are factories, while buyer/support repositories and `OrderActionsApi` are lazy singletons. Every bloc is provided globally in `main.dart`'s `MultiBlocProvider`, so feature widgets assume they are already in scope.

`AdminCubit` and `BuyerCubit` are both just `Cubit<int>` holding a bottom-nav index — not domain state. `BuyerCubit` is created by the buyer dashboard itself, not registered in `get_it`.

Product categories live in `lib/core/constants/product_categories.dart` (`kProductCategories`, `productMatchesCategory`). Admins manage the `categories` collection; buyers and creators fall back to the constant list.

### Presentation layout

`presentation/pages/` are full screens, `presentation/views/` are tab bodies hosted inside a dashboard shell, `presentation/widgets/` are shared components.

Styling: light theme only (`AppTheme.lightThemeMode`). Take colors from `AppColors` in `lib/core/theme/app_theme.dart` (cream / pink / terracotta) rather than literals; fonts are Playfair Display + Montserrat via `google_fonts`. Sizes are plain logical pixels; wide screens are handled by `PageWidth` (see Screen sizes).

Buyer screens have their own look, taken from the Home tab (the cream of its arched panel as the page colour, ivory cards with thin gold outlines, deep-maroon heavy Montserrat headings, gold-outlined pill fields, maroon pill buttons): `BuyerTheme` / `BuyerColors` in `lib/features/buyer/presentation/theme/buyer_theme.dart`. The Home backdrop (grainy pink field, scalloped cream arch) is drawn in code by `ArchBackdrop` in `widgets/arch_backdrop.dart`; the other dashboard tabs are wrapped in `BuyerTabFrame`, which puts a strip of the same pink with a scalloped edge (`ScallopedHeader`) behind the status bar. `BuyerBackground` applies that theme along with the page colour, so wrap every buyer page in it and style through the theme (`Card`, `FilledButton`, `AppBar`, `TextField`, … need no per-widget colours); use `BuyerHeading` / `BuyerPageHeader` for headings. A page that opens dialogs or sheets from its `State` context must keep that state *below* `BuyerBackground` (see `CheckoutPage` → `_CheckoutBody`), or they fall back to the app theme. The Home tab itself is deliberately left on the app theme inside the dashboard. `SupportCenterPage` is shared with creators and takes the buyer look through a `pageWrapper`.

Cart contents and quantities are **buyer UI state backed by SharedPreferences**, never Firestore. Checkout re-sends the whole cart to the API.

## Payment flow

This is the most intricate path in the codebase and spans Dart, Node, and Firestore rules. Entry point: `lib/features/buyer/presentation/pages/checkout_page.dart` driving `lib/core/services/razorpay_service.dart`.

1. **Create order** — client POSTs `/api/create-order` with a Firebase ID token and cart lines of `{productId, quantity, customizations}`. **The client never sends prices.**
2. **Server prices the cart** — `server/checkout.js` `priceCart()` re-reads each product from Firestore, rejects inactive/out-of-stock products and unknown customization options (free-text customizations are accepted up to 200 chars), and computes unit prices. `api/create-order.js` then adds a flat fee per *distinct creator* (`server/fees.js`), creates the Razorpay order, and writes `paymentIntents/{razorpayOrderId}` with the priced snapshot. Shared handler plumbing (CORS, credentials, body parsing) is in `server/http.js`; Firebase Admin and ID-token verification in `server/auth.js`.
3. **Checkout UI** — on web, `RazorpayService` calls `window.openMadeByHandsRazorpay` (defined in `web/razorpay_checkout.js`, loaded from `web/index.html`) through the conditional import `razorpay_checkout_stub.dart` / `razorpay_checkout_web.dart`. On Android/iOS it uses the `razorpay_flutter` SDK.
4. **Finalize** — client POSTs `/api/finalize-payment`. The server verifies the HMAC-SHA256 signature with `crypto.timingSafeEqual`, re-fetches the order and payment from Razorpay's REST API (`server/razorpay.js`), and confirms status `captured`, matching amounts, and `notes.buyer_id == uid`. Then, in one Firestore transaction: decrement product stock, write **one `orders/{orderId}` document per creator** (all sharing `checkoutId`), mark the intent `paid`, and `create` `paymentReceipts/{paymentId}`. Creator/buyer notifications are a best-effort batch afterwards.
5. **Failure after capture** — the handler refunds through Razorpay and returns HTTP 409 with `refunded: true`, which the client surfaces as a distinct error. If finalize cannot be reached after a captured payment, the checkout page keeps the payment and offers "Retry order confirmation".
6. **Rejection** — creators and admins call `/api/reject-order` (`OrderActionsApi`). In a transaction it restores stock and `orderCount` and marks the order `Rejected`/`payoutStatus: cancelled`, then refunds `buyerPayableAmount`. A failed refund leaves `refundStatus: 'failed'`; calling the endpoint again retries the refund (admin "Retry refund").

Key invariants:

- **The idempotency key is `paymentReceipts/{paymentId}`.** A retry finds the existing receipt and returns the original `orderIds`. `RazorpayService.finalizePaidOrder` retries once on network timeouts, so finalize must stay idempotent.
- New endpoints call `applyCors(req, res)` from `server/http.js` (driven by `PAYMENT_ALLOWED_ORIGINS`).

## Money and status conventions

- **All Firestore amounts are integer rupees.** Paise exist only at the Razorpay boundary (`× 100`).
- The buyer pays `subtotal + flatFee`. The percentage commission applies **only when `subtotal > commissionThreshold`** and is deducted from the creator's subtotal, so `creatorNetAmount` can never go negative.
- Rates come from `settings/platform_economics` (`flatFee`, `percentFee`, `commissionThreshold`), defaulting to 50, 5, and 999. All three are admin-editable from Admin → Settings.
- This fee math is **duplicated**: `PlatformFeeCalculator` in `lib/features/orders/domain/entities/marketplace_order.dart` (covered by `test/platform_fee_calculator_test.dart`) and `computeOrderFees` in `server/fees.js` (covered by `npm test`). Change both together.
- Fees are snapshotted onto each order (`flatFee`, `commissionRate`, `commissionAmount`, `platformFee`, `creatorNetAmount`); Admin Finance derives balances from those stored values, so never recompute historical orders.
- **Order status strings are mixed-case in the database** — the API writes `'Placed'`, and older records use `'Accepted'`, `'pending'`, `'Completed'`. Always compare through `OrderStatus.normalize()` / `.label()` / `.shipmentStep()` in `lib/features/orders/domain/order_status.dart` instead of raw string equality.

## Security model (`firestore.rules`)

The rules are load-bearing, not advisory — deploy them alongside API changes.

- `paymentIntents` and `paymentReceipts` are `allow read, write: if false` — Admin SDK only.
- Clients can never create orders. **Any feature that produces a real order must go through the API**, not a client Firestore write.
- Creators may update orders only via a key whitelist (`status`, `updatedAt`, `consignmentNumber`, `carrierName`, `deliveredAt`) and only to forward fulfilment statuses (`Confirmed` … `Delivered`). Rejection goes through the API. Payout/payment/refund fields are super-admin only. Adding a creator-editable order field requires a rules change.
- Users may self-update only `name`, `phone`, `email`, `updatedAt` and the deactivation fields; only super admins change roles.
- Products: only verified creators create them, always `Pending Approval` + inactive; creator edits go back to review; creators may toggle `isActive` (approved listings only) and `stock` directly.
- `admin_logs` is the admin activity log: append-only, created only by the acting admin/manager (`actorUid == auth.uid`), readable only by super admins. New admin actions that change data should call `AdminLogRepository.log` (AdminBloc does for its events; views that write directly do it themselves). Logging is best-effort and must never block the action.
- `creator_verifications` (documents) and `creator_bank_accounts` (payout details) are private to the owner and admins / super admins.
- Product ownership is checked against **either** `creatorUid` **or** `creatorId`; both spellings exist in the data, and `server/checkout.js` falls back the same way.
- Storage rules are in `storage.rules` (`firebase deploy --only storage`). Uploads go to `creator_profiles/{uid}/…` and `products/{uid}/…`. The web build loads these images with `Image.network`, which needs CORS on the bucket: apply `storage-cors.json` once with `gcloud storage buckets update gs://madebyhands-77f87.firebasestorage.app --cors-file=storage-cors.json` (or `gsutil cors set storage-cors.json gs://madebyhands-77f87.firebasestorage.app`). Without it every Storage image is blank on web (Android/iOS are unaffected).

## Notifications, stories and visitor counts

- **Push** is server-delivered. The app never writes FCM messages itself: `NotificationMessagingService.sendPushNotification` POSTs `/api/send-push` (`server/push.js` resolves tokens from `users/{uid}/devices/*` with the Admin SDK, sends with `sendEachForMulticast`, prunes dead tokens). Non-admins may notify `'admin'`, themselves, or someone they share an order with. Server events (new order, rejection, failed refund, moderation) go through `notify` in `server/push.js`, which writes the in-app entry and pushes; buyers' order entries are derived from the order, so buyers only get `pushTo`. In the app, push only after the write has committed. Admin announcements: `/api/broadcast-push` → FCM topic `announcements` (every install subscribes in `initializeSystem`) plus one `notifications` entry per account (`type: 'announcement'`). Call `NotificationMessagingService.instance.unregister()` **before** signing out (it deletes the token while the user can still write). The website cannot receive pushes but does send them.
- **Stories & facts** live in `stories/` (`lib/features/stories/`); the buyer and creator home screens both render the shared `StoriesSection`, which hides itself when nothing is published or `StoryRepository` is not registered (tests that don't care need no fake). The admin screen is `AdminStoriesView`.
- **Orders on the web**: buyer order lists use `resilientQuery` (`lib/core/utils/resilient_query.dart`), which reconnects after a dropped Firestore listener and tops up with a server read, so a just-placed order always shows. Creator status changes push the buyer only for Confirmed / In-Transit / Out for Delivery / Delivered (`OrderStatus.buyerPush`) and record `statusTimes`; In-Transit requires 1–4 `dispatchPhotos`.
- **Address auto-fill**: `/api/address-lookup` (signed-in) wraps India Post PIN data and OpenStreetMap reverse geocoding (`server/address.js`); the client is `AddressLookupService`. Location permission is asked only when "Use my current location" is tapped.
- **Share links** are `https://www.madebyhands.shop/p/<productId>` and `/s/<creatorId>` (`ShareLinks`). `vercel.json` routes them to `api/share-preview.js`, which returns the app's index.html with that item's Open Graph tags. Vercel serves real files before rewrites, so a preview can't be attached to `/?product=` links (those still open the product).
- **Visitor counts**: `VisitTracker.record()` runs once per launch and POSTs `/api/track-visit` (no auth, random install id, once per id per day, IST days). Admin Overview reads `site_stats*`.
- New admin sections are appended to `_sections` in `admin_dashboard_page.dart` after Activity Logs so the bell's indices (1, 2, 4, 6, 12) stay valid.

## Reporting and blocking

`lib/features/safety/` (Google Play requires it for user content). Reports go to `reports/` and Admin → Reports; blocks are `users/{uid}/blocked/{uid}`. `BuyerBloc` leaves blocked people out of `products` and `creators`; the product page hides their reviews. The privacy policy and deletion pages for Google Play are `web/privacy.html` and `web/delete-account.html` (served at `/privacy` and `/delete-account`); `test/privacy_pages_test.dart` checks the policy matches the app.

## Environment variables

Server (Vercel): `RAZORPAY_KEY_ID`, `RAZORPAY_KEY_SECRET`, `FIREBASE_SERVICE_ACCOUNT_JSON`, `PAYMENT_ALLOWED_ORIGINS`, `CRON_SECRET` (long random string; protects `/api/cart-reminders` and `/api/purge-accounts`). The service account must belong to project `madebyhands-77f87`, and allowed origins must include the deployed web origin, or ID-token verification and CORS will fail in confusing ways.

Client (`--dart-define`): `PAYMENT_API_BASE_URL` (required for Android/iOS; web falls back to its own origin) and `GOOGLE_CLIENT_ID` (web Google Sign-In). The Razorpay secret never reaches the client — the public key id is returned by `/api/create-order`.

Use Razorpay **test** credentials until checkout and verification have been exercised end to end.

## Terms and Conditions

The approved terms live in `lib/core/legal/terms_text.dart` (wording must match the signed-off document) and are shown by `TermsDocument` on both the buyer and creator Terms pages. Facts the text quotes (version, effective date, notice address, grievance officer phone) are in `lib/core/legal/legal_info.dart`; an empty value drops its line instead of showing a blank. The privacy policy (`privacy_text.dart`) works the same way and is shared by buyers and creators; `web/privacy.html` is its public copy. Once the business is registered, update clause 1.1 of both. Creators must tick "I agree" before submitting verification (`termsAcceptedVersion`/`termsAcceptedAt` are saved on `creator_verifications`); the role-selection page tells new users that continuing means they are 18+ and accept the terms.

## Tests

`test/` holds the Flutter test files and does not initialize Firebase. Widget tests that render the home screens register `FakeStoryRepository` (`test/helpers/`) in `setUp` and `serviceLocator.reset` in `tearDown`. Widget tests inject `MockBuyerRepository` (`lib/features/buyer/data/mock_buyer_repository.dart`) and call `SharedPreferences.setMockInitialValues({})` in `setUp`. Keep new tests off live Firebase by depending on repository interfaces.

`test/api/` holds Node tests for the payment API (`npm test`) using a fake Firestore and stubbed Razorpay/auth; they need no network or credentials.

## Docs conventions

- `docs/firestore-schema.md` — shared collection/field contract across panels.
- `docs/buyer-firestore-schema.md` — buyer-facing contract.
- `docs/daily-log.md` — dated sections per workday recording per-role ownership and integration notes. The team convention is to append a new dated section rather than edit history; the file currently contains some duplicated sections from branch merges.

## Cart reminders and abandoned carts

The cart itself stays on the device (SharedPreferences). `CartSnapshotSync` (`lib/features/buyer/data/cart_snapshot_sync.dart`, called from `BuyerBloc._persistCart` and on cart load) keeps a tiny summary in `cart_snapshots/{uid}`: `itemCount`, `units`, `firstItemName`, `updatedAt` (cart changed), `lastSeenAt` (any activity, touched at most every 30 min); an empty cart deletes it. Vercel Cron calls `/api/cart-reminders` daily at 13:30 UTC (7 pm IST; Hobby plan = once a day, ±59 min). `server/cartReminders.js` sends ONE push per cart version (idle 24 h to 7 days, `reminderSentAt` older than `updatedAt`) with category `cart`, then stamps `reminderSentAt` (Admin SDK only; rules forbid clients changing it). The admin Overview "Carts left behind" block (`AbandonedCartsSection`, `CartStats`) shows counts plus a list of up to 20 forgotten carts with each buyer's name and email (admins can already read `users`); the Privacy Policy should mention the cart summary. Needs `CRON_SECRET` on Vercel and `firebase deploy --only firestore:rules`.

## In-app help (`lib/features/guide/`)

- `TourHost` (`coach_tour.dart`) wraps each role's dashboard and runs its first-time tour once per device; stops point at widgets through `GlobalKey`s. `tourReplays` runs it again.
- `UserGuidePage` / `UserGuideView`: picture guides (`guide_tasks.dart`, drawn by `PhoneSketch`) and written questions (`guide_content.dart`). Both quote button names exactly, so update them whenever a screen, button or rule changes.
- "Take me there" and the creator setup checklist (`creator_checklist.dart`) set `guideRequests`; the matching dashboard opens the screen. Admin destinations hold section indices, so keep the order of `_sections`.
- `FirstTimeTip` is a one-time tip; `GuideMemory` remembers what was seen (`guide_seen_<id>`). Widget tests of a dashboard should set that key, or the tour appears.

## Screen sizes

- `PageWidth` (`lib/core/widgets/page_width.dart`) centres a page on tablets and laptops; `BuyerBackground(maxWidth:)` applies it. Use it around the body of any new page. `isWideScreen` (1000 px) switches to laptop layouts such as the admin side menu.
- `AppScrollBehavior` lets a mouse drag swipeable areas on the web.
- `test/responsive_layout_test.dart` builds every main screen at six sizes on fake Firestore data (`test/helpers/fake_firestore.dart`) and fails on overflow; add new screens to its list.

## Website design (laptop browsers)

- `lib/features/web/` holds the website look: `web_kit.dart` (colours, type, buttons, cards), `web_shell.dart` (header, footer, `WebPage`, `WebNav`) and whole pages. It is used only when `useWebDesign` is true: a browser at least 1000 px wide. Phones, narrow windows and the Android/iOS apps keep the app's screens.
- Screens that exist in both looks keep one state class. The website layout is a `part` file next to the screen (`checkout_web.dart`, `creator_orders_web.dart`, …) and calls the same private methods, so change behaviour once, in the screen. Pick the layout with `isWebPage(context)`.
- Pages open inside `WebShell`'s own navigator. In the two dashboards use `_navigator`/`_push`, not `Navigator.of(context)`. Pages named `webCheckoutPage` or `webFormPage` stay open when the window becomes too narrow, so no payment or half-filled form is lost.
- Tests turn the look on with `debugWebDesign = true` (`test/web_design_test.dart`, and the "website page" list in `test/responsive_layout_test.dart`).

## Account deactivation, product drafts, reorder

- Deactivate (buyer and creator): `AuthRemoteDataSourceImpl.deactivateAccount`
  pauses the account; sign-in reactivates it (`_reactivate`).
- Delete does the same and adds `deletionRequestedAt`. Vercel Cron calls
  `/api/purge-accounts` daily; `server/accountPurge.js` deletes accounts 30 days
  after the request (not while an order is open or a payout is owed) and keeps
  a paid creator's bank and verification records until `retainUntil`, 8 years
  after the last payout. This implements Privacy Policy 12.1 to 12.3 and
  `web/delete-account.html`: change them together.
- Deleting or
  deactivating an account, and deleting a product that is in an order, are
  refused while the related order is active (`OrderStatus.isActive`). The check
  runs in the app, not in Firestore rules.
- A new product's form is saved on the device as a draft (`ProductDraftStore`,
  up to 10 per creator). Add product then asks which draft to finish or whether
  to start another (`showProductDraftPicker`); a draft is removed once the
  product is sent for review.
- Forms that can lose typed text are wrapped in `DiscardGuard`
  (`lib/core/widgets/discard_guard.dart`), which asks before leaving. Sheets
  that use it need `enableDrag: false`, since dragging skips the question.
- Android draws the app behind its navigation bar. `SystemBarPadding`
  (`MaterialApp.builder` in `main.dart`) keeps every page, sheet and dialog above
  it, so do not add bottom padding for it anywhere else.
- Reorder (`ReorderPlan`) puts a past order's still-available items back in the
  cart; notification taps and "View cart" go through `buyerTapRequests`.
