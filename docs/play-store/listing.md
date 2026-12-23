# Google Play listing

Copy each part into Play Console. The client should approve the wording and
the Data safety answers before they are submitted.

## Main store listing

**App name** (30 letters at most)

    MadeByHands: Handmade Shop

**Short description** (80 letters at most)

    Buy paintings, pottery, textiles and more directly from the people who make them

**Full description**

    MadeByHands is a marketplace for handmade pieces from independent artisans in India. Every piece has a maker, and you can see who they are before you buy.

    SHOP
    • Paintings, pottery, textiles, jewellery, home decor, paper goods and more
    • Search and filter by category, price and availability
    • Ask for custom options when the maker offers them
    • Buy from several makers and pay once, through Razorpay
    • Follow every order from the maker's studio to your door

    KNOW THE MAKER
    • Visit each maker's store and read their story
    • Makers are checked before they can sell
    • Read reviews from people who bought the piece

    SELL YOUR WORK
    • Open a store under your own name
    • Set your own prices, stock and shipping time
    • Manage orders, invoices and earnings in one place

    Questions? Write to contact@madebyhands.shop

**Pictures** (in this folder)

- Icon: `icon-512.png`
- Feature graphic: `feature-graphic-1024x500.png`
- Phone screenshots, in this order: `phone-1-home.png` to
  `phone-7-studio-earnings.png`
- 7-inch and 10-inch tablet screenshots: `tablet-1-home.png` to
  `tablet-4-studio-orders.png` (the same four for both)

The screens are the real app filled with sample products, makers and orders.
Replace them with real listings once there are enough.

## Store settings

- Type: App. Category: Shopping
- Email: contact@madebyhands.shop
- Website: https://www.madebyhands.shop

## App content

- Privacy policy: https://www.madebyhands.shop/privacy
- Ads: No
- App access: all of the app needs a Google sign-in. Give Google a test account
  that has both a buyer and a verified creator side.
- Target audience: 18 and over
- News app, government app, health features: No
- Financial features: none (Razorpay takes the payments)
- Content rating questionnaire: people can post content (listings, reviews) and
  it can be reported and blocked; the app sells physical goods; no gambling,
  violence or adult content; precise location is not shown to other users

## Data safety

- Collects data: Yes. Encrypted in transit: Yes. People can ask for deletion: Yes
- Deletion page: https://www.madebyhands.shop/delete-account

| Data | Why | Required? |
| --- | --- | --- |
| Name, email address, user IDs | Account, orders | Yes |
| Phone number, address | Delivery, and pickup for creators | Yes, to order or sell |
| Government ID, business details (Other info) | Checking creators | Creators only |
| Payment info: creators' bank account, UPI, PAN | Payouts | Creators only |
| Purchase history | Orders, invoices | Yes |
| Precise and approximate location | Fills in an address when the person taps the button; not stored | Optional |
| Photos | Listings, profile, packed orders, creator checks | Optional for buyers |
| Other user content: reviews, support messages, reports | Reviews, help, safety | Optional |
| App interactions: wishlist, cart summary, visit count | App features, reminders, counting visits | Yes |
| Device or other IDs: push token, random install id | Notifications, counting visits | Yes |

Buyers' card details are typed into Razorpay and never reach us. Check
Razorpay's own Data safety guidance for anything its SDK adds. A maker sees the
buyer's name, phone and address to deliver the order.
