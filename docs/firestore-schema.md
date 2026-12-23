# Shared Firestore schema

This contract is shared by the buyer, creator and admin panels and by the
payment API (`api/` + `server/`). Firestore is schemaless, so the app models,
repository mappers and `firestore.rules` enforce these fields. All amounts are
**integer rupees**; paise exist only at the Razorpay boundary.

## Users — `users/{uid}`

`uid`, `email`, `name`, `phone`, `role`, `isVerified`, `isSuspended`,
`createdAt`, `updatedAt`.

- `role`: `buyer`, `creator` (`seller` is a legacy alias), `manager`,
  `super_admin` (legacy `admin` is a manager unless the email is on the root
  super-admin list in `firestore.rules`).
- Users may change only `name`, `phone`, `email`, `updatedAt` (and the
  deactivation fields below) on their own document.
- Deactivation: `isDeactivated`, `deactivatedAt`, `deactivatedProductIds[]`
  are set when the person pauses their account (blocked while they have an
  active order). A creator's live products are switched off and their
  `creator_profiles.isDeactivated` is set; signing in again clears all of it
  and republishes the products listed in `deactivatedProductIds` that are still
  `Approved`. Deleting also sets `deletionRequestedAt` and `deletionReason`;
  `/api/purge-accounts` deletes the account 30 days later. Managers may suspend/verify but never change roles; only super
  admins change roles.
- Subcollections (owner only): `favorites/{productId}`, `blocked/{uid}` (`name`,
  `createdAt`; people whose products, store and reviews are hidden), `addresses/{addressId}` and
  `devices/{fcmToken}` (`token`, `platform`, `updatedAt` — push-notification
  tokens; written by the app on sign-in, deleted on sign-out, read by the server).

## Creator profiles — `creator_profiles/{uid}` (public)

`uid`, `name`, `businessName`, `profileImage`, `bio`, `location`,
`socialLinks[]`, `portfolio[]`, `story`, `verificationStatus`,
`verificationNote`, `createdAt`, `updatedAt`.

Profiles are not asked for a craft category at sign-up or anywhere else;
older docs may still carry a stale `category` string from before this was
removed, but nothing reads it.

- `verificationStatus`: `Unverified` → `In-Process` (documents submitted) →
  `Verified` or `Rejected` (with `verificationNote`). Creators can only set
  `Unverified`/`In-Process`; admins decide.
- Profile edits merge the editable fields only, so they never reset the
  verification status.

## Verification documents — `creator_verifications/{uid}` (private)

`uid`, `businessName`, `address`, `latestPhoto`, `idCard`, `submittedAt`,
`termsAcceptedVersion`, `termsAcceptedAt` (written when the creator ticks "I
agree" to the Terms and Conditions before submitting; terms section 4.9).
Readable by the creator and admins only. Older profiles kept these fields on
the public profile; the admin review screen falls back to them.

## Payout details — `creator_bank_accounts/{uid}` (private)

`accountHolderName`, `accountNumber`, `accountType`, `bankName`, `branchName`,
`ifscCode`, `upiId?`, `panNumber?`, `createdAt`, `updatedAt`. Written by the
creator; readable by the creator and super admins (Finance).

## Products — `products/{productId}`

`name`, `description`, `images[]`, `category` (display string),
`categories[]` (1–2 names from the `categories` collection), `price`, `stock`,
`materials`, `dimensions`, `weight`, `shippingInfo` (e.g. `5 days`; older products may hold free text), `creatorUid`,
`creatorName`, `status`, `isActive`, `isCustomizable`, `isFramed?`, `isPrinted?`,
`customizations[]`, `predefinedCustomizations[]`, `orderCount`,
`wishlistCount`, `approvedBy`, `approvedByEmail`, `approvedAt`,
`rejectionReason`, `editHistory`, `createdAt`, `updatedAt`.

- Only verified creators may create products; new and edited listings are
  `status: 'Pending Approval'`, `isActive: false` until an admin approves.
- Creators may publish/unpublish an approved listing (`isActive`) and change
  `stock` without another review.
- `orderCount` is incremented by the payment API; `wishlistCount` moves by ±1
  when shoppers save/unsave. The home feed ranks "Popular picks" by
  `orderCount × 3 + wishlistCount`.
- Each customization: `name`, `description`, `additionalPrice`, `images[]`,
  `isMultipleSelection`, `options[]` (empty options = free-text input).
- Reviews: `products/{productId}/reviews/{buyerId}` with `rating` (1–5),
  `comment`, `buyerName`, `createdAt`/`updatedAt`; only buyers with a
  delivered purchase can review.

## Categories — `categories/{slug}`

`name`. Managed by admins; seeded from `kProductCategories`
(`lib/core/constants/product_categories.dart`) on first admin load. Buyers and
creators fall back to the same default list.

## Orders — `orders/{orderId}`

Created **only** by `/api/finalize-payment` (Admin SDK). One document per
creator; all documents from one checkout share `checkoutId`.

- `checkoutId` (the Razorpay order id), `paymentId`, `buyerId`, `buyerName`,
  `buyerEmail`, `buyerPhone`, `creatorId`, `creatorName`
- `items[]`: `productId`, `name`, `category`, `image`, `creatorId`,
  `creatorName`, `quantity`, `baseUnitPrice`, `customizationPrice`,
  `unitPrice`, `customizations` (map of name → values)
- `shippingAddress`: `recipientName`, `phone`, `addressLine`, `city`, `state`,
  `postalCode`
- `subtotal`, `flatFee`, `commissionRate`, `commissionAmount`, `platformFee`,
  `creatorNetAmount`, `buyerPayableAmount`
- `status`: `Placed` → `Confirmed` → `Processing` → `In-Transit` → `Shipped`
  → `Out for Delivery` → `Delivered`, or `Rejected`. Older records may hold
  `pending`, `Accepted`, `Completed`; always compare through `OrderStatus`.
- `carrierName`, `consignmentNumber` (set when moving to In-Transit),
  `deliveredAt`, `rejectionReason`, `rejectedBy`
- `paymentStatus`: `paid`; `payoutStatus`: `pending` → `paid` (recorded by a
  super admin in Finance after delivery) or `cancelled`; `payoutReleasedAt`
- `refundStatus`: `processing`, `refunded` or `failed` (+ `refundId`,
  `refundedAmount`) after a rejection
- `stockReserved`, `isSample`, `createdAt`, `updatedAt`

Fees are snapshotted when the order is placed (`server/fees.js`, mirrored by
`PlatformFeeCalculator`):

```text
commission       = subtotal > commissionThreshold ? round(subtotal × percentFee / 100) : 0
buyer pays       = subtotal + flatFee          (flatFee per creator)
platformFee      = flatFee + commission
creatorNetAmount = subtotal - commission
```

`commissionThreshold` defaults to 999 but, like `flatFee`/`percentFee`, is
admin-configurable (see Platform settings below).

Creators may update only `status` (forward fulfilment values),
`consignmentNumber`, `carrierName`, `deliveredAt`, `updatedAt`. Rejections go
through `/api/reject-order`, which restores stock and refunds the buyer.

## Payment records (API only)

- `paymentIntents/{razorpayOrderId}`: priced cart snapshot, status
  `pending` → `paid` / `refunded`.
- `paymentReceipts/{paymentId}`: idempotency key for finalize.

Both are `allow read, write: if false` for clients.

## Order fulfilment extras

Creators also write, alongside `status`:

- `statusTimes.{confirmed|processing|in_transit|shipped|out_for_delivery|delivered}`
  — server timestamp of each step, shown on the buyer's timeline.
- `dispatchPhotos` — 1–4 download URLs of packed-item photos (Storage
  `order_dispatch/{orderId}/…`), required when moving to In-Transit. Readable
  by the buyer, the creator and admins.
- `refundedAt` (API) — when Razorpay accepted the refund. Buyers see "Refund
  initiated" until 7 business days after it, then "Refunded".

## Notifications — `notifications/{id}`

`type`, `title`, `message`, `createdAt`, `isRead`, plus `creatorUid` (creator
inbox), `userId` (buyer inbox) or neither with `type: 'admin'` (admin bell;
`category`, `targetId`). Owners may only flip `isRead` or delete their own.

Phone (push) notifications are separate from this collection: the app asks
`/api/send-push` to deliver through Firebase Cloud Messaging, and the API also
pushes new and rejected orders, failed refunds and account warnings itself. Announcements go through
`/api/broadcast-push` to the FCM topic `announcements`, and the same call adds
one entry per account here (`type: 'announcement'`, `userId` and `creatorUid`
both set).

## Announcements — `broadcasts/{id}`

History of admin announcements: `title`, `message`, `sentBy`, `sentByName`,
`createdAt`. Written only by `/api/broadcast-push`; admins and managers read.

## Stories & facts — `stories/{id}`

The admin-written "Interesting Facts & Stories" shown on the buyer and creator
home screens: `title`, `description`, `imageUrl` (Storage `stories/{id}/…`),
`kind` (`story` | `fact`), `isPublished`, `isDraft`, `sortOrder`, `createdAt`,
`updatedAt`. A draft is what the editor saves when an admin leaves it
unfinished: always unpublished, may be untitled or have no picture.
Anyone signed in reads published entries; drafts and all writes are admin or
manager only.

## Visitor counts — `site_stats`, `site_stats_daily`, `site_visitors`

Written only by `/api/track-visit` (the app sends a random install id once per
launch; each id counts once per day, days are India Standard Time).
`site_stats/total` → `uniqueVisitors`, `visitDays`;
`site_stats_daily/{YYYY-MM-DD}` → `visitors`, `newVisitors`,
`byPlatform.{android|ios|web}`; `site_visitors/{id}` is the dedupe record and
is not readable by clients. Admins and managers read the first two.

## Cart summaries — `cart_snapshots/{uid}`

Written by the buyer app (own document only), read by the owner and admins. Holds no prices or contact details: `buyerId`, `itemCount`, `units`, `firstItemName` (≤ 80 chars), `updatedAt` (cart last changed), `lastSeenAt` (last activity). `reminderSentAt` is set only by `/api/cart-reminders` (Admin SDK). The document is deleted when the cart is emptied.

## Support tickets — `support_tickets/{ticketId}`

`userId`, `userRole`, `userName`, `subject`, `type`, `status` (`open` /
`resolved`), `lastMessage`, `createdAt`, `updatedAt`. Messages live in
`support_tickets/{ticketId}/messages/{messageId}` with `senderId` (the real
uid), `senderRole`, `message`, `createdAt`.

## Reports — `reports/{id}`

Reviews, products and creators reported from the app: `kind` (`review` |
`product` | `creator`), `productId`, `reportedUserId`, `title`, `excerpt`,
`reason`, `details`, `reporterId`, `reporterName`, `status` (`open` |
`resolved`), `createdAt`, `resolvedBy`, `resolvedAt`. Anyone signed in may
create one as themselves; only admins and managers read or resolve them.

## Platform settings — `settings/platform_economics`

`flatFee`, `percentFee`, `commissionThreshold`, `updatedAt`. Written by super
admins only; read by checkout and the payment API (defaults 50, 5, and 999
respectively). All three are editable from Admin → Settings → Platform
economics.

## Admin activity log — `admin_logs/{id}`

Append-only record of what admins and managers changed. Written from the admin
panel by the acting admin; only super admins can read it; entries can never be
edited or deleted (see `firestore.rules`).

- `actorUid`, `actorName`, `actorEmail`, `actorRole` — who did it
- `action` — stable key such as `creator.verified`, `creator.rejected`,
  `creator.revoked`, `product.approved`, `product.rejected`, `category.added`,
  `category.deleted`, `category.reset`, `user.suspended`, `user.reinstated`,
  `settings.fees_updated`, `story.created`, `story.updated`, `story.published`,
  `story.deleted`, `announcement.sent`, `order.rejected`, `order.refund_retried`,
  `payout.released`, `review.removed`, `report.resolved`, `access.granted`, `access.role_changed`
- `category` — `creator` | `product` | `order` | `payout` | `category` | `user` |
  `access` | `stories` | `announcement` | `settings` (drives the filter chips)
- `summary` — plain-language sentence shown in the log
- `targetId` — id of the affected document, when there is one
- `createdAt` — server timestamp

Logging is best-effort: a failed log write never blocks the admin action.

## Deployment note

`firestore.rules` is load-bearing. Deploy it together with the API:
`firebase deploy --only firestore:rules`.
