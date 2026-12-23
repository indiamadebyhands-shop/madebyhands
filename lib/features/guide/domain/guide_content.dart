import 'package:flutter/material.dart';
import 'package:madebyhands/core/constants/support_contact.dart';

/// The words of the in-app user guide ("How to use the app").
///
/// Button and tab names are written exactly as they appear on screen. When a
/// screen changes, change its steps here too. Fees are described without
/// amounts because admins can change them in Settings.

enum GuideAudience {
  buyer('Buying'),
  creator('Selling'),
  admin('Admin');

  final String label;
  const GuideAudience(this.label);
}

/// One question a person might have, with the steps that answer it.
class GuideTopic {
  final String title;
  final List<String> steps;

  /// Something worth knowing that is not a step.
  final String? note;

  const GuideTopic(this.title, this.steps, {this.note});

  bool matches(String needle) =>
      title.toLowerCase().contains(needle) ||
      steps.any((step) => step.toLowerCase().contains(needle)) ||
      (note?.toLowerCase().contains(needle) ?? false);
}

class GuideSection {
  final String title;
  final IconData icon;
  final List<GuideTopic> topics;

  const GuideSection(this.title, this.icon, this.topics);
}

List<GuideSection> guideFor(GuideAudience audience) => switch (audience) {
  GuideAudience.buyer => _buyerGuide,
  GuideAudience.creator => _creatorGuide,
  GuideAudience.admin => _adminGuide,
};

/// The sections of [audience]'s guide with only the topics that contain
/// [query]. A section whose title matches keeps all its topics.
List<GuideSection> searchGuide(GuideAudience audience, String query) {
  final needle = query.trim().toLowerCase();
  final sections = guideFor(audience);
  if (needle.isEmpty) return sections;
  return [
    for (final section in sections)
      if (section.title.toLowerCase().contains(needle))
        section
      else if (section.topics.any((topic) => topic.matches(needle)))
        GuideSection(
          section.title,
          section.icon,
          section.topics.where((topic) => topic.matches(needle)).toList(),
        ),
  ];
}

const _buyerGuide = <GuideSection>[
  GuideSection('Getting started', Icons.flag_outlined, [
    GuideTopic('Create your account', [
      'Tap "Sign in with Google" and choose your Google account.',
      'Enter your 10-digit mobile number.',
      'Choose "I am a Buyer" to shop, or "I am a Creator" to sell.',
    ], note: 'There is no separate password. You always sign in with Google.'),
    GuideTopic('Find your way around', [
      'Home: categories, stories and the search bar.',
      'Shop: every product, with search and filters.',
      'Wishlist: the pieces you saved.',
      'Cart: what you are about to buy.',
      'Account: your orders, addresses, help and settings.',
    ]),
  ]),
  GuideSection('Finding products', Icons.search, [
    GuideTopic('Search and filter', [
      'Open Shop and type a product, category or creator name.',
      'Tap "Sort" to order by price, newest or most popular.',
      'Tap "Filter" to choose a price range, items that can be customised, or one or more categories. Then tap "Apply".',
      'Tap "In stock" to hide sold-out items, and "Clear" to remove your filters.',
    ]),
    GuideTopic('Browse by category', [
      'On Home, tap a category, or "See all" for the full list.',
      'Inside a category you can search and narrow it down further.',
    ]),
    GuideTopic('Visit a creator\'s store', [
      'In Shop, tap "Creators" to see verified creators. You can search by creator, studio or location.',
      'Or tap the creator\'s name on any product.',
      'The store shows their story, exhibition photos, social links and all their products.',
    ]),
    GuideTopic('Read a product page', [
      'Swipe through the photos, then check the price, description, materials, dimensions and shipping time.',
      'Paintings can also show whether they are framed and whether they are a print.',
      'Reviews at the bottom come only from people who received the product.',
    ]),
    GuideTopic('Save or share a product', [
      'Tap the heart to save a product to your Wishlist. Tap it again to remove it.',
      'You can search inside your Wishlist.',
      'Tap the share icon to send the product link to anyone.',
    ]),
  ]),
  GuideSection('Cart and payment', Icons.shopping_cart_outlined, [
    GuideTopic('Customise a product', [
      'If a product can be customised, its choices are under "Customize this product".',
      'Pick what you want. Any extra price is added straight away.',
    ], note: 'Choices are optional. The creator sees what you picked.'),
    GuideTopic(
      'Add to cart or buy now',
      [
        'Tap "Add to cart" to keep shopping, or "Buy now" to go straight to payment.',
        'In Cart, use + and − to change the quantity, or remove an item.',
        'Tap "Review and place order" when you are ready.',
      ],
      note:
          'You cannot add more than the creator has in stock. If you leave items in your cart, we may send you one reminder.',
    ),
    GuideTopic('Add a delivery address', [
      'Open Account, then "Saved addresses", then "Add address". You can also add one at checkout.',
      'Type your PIN code and the city and state fill in for you, or tap "Use my current location".',
      'Check the details, then tap "Save address".',
      'Use the menu on an address to edit it, delete it or make it your default.',
    ]),
    GuideTopic(
      'Pay for your order',
      [
        'Choose the delivery address and check the order summary.',
        'Tap "Pay securely" and pay by UPI, card or net banking through Razorpay.',
        'Wait on the screen until the order is confirmed.',
        'If you paid but the order was not confirmed, tap "Retry order confirmation". Do not pay again.',
      ],
      note:
          'A platform fee is added for each creator in your cart. You see the exact amount before you pay. We never ask for your OTP, UPI PIN or card details.',
    ),
    GuideTopic('Buying from more than one creator', [
      'You pay once, and each creator\'s items become a separate order.',
      'Each order is shipped and tracked on its own.',
    ]),
  ]),
  GuideSection('After you order', Icons.local_shipping_outlined, [
    GuideTopic('Track an order', [
      'Open Account, then "My orders". Search by order number or product if you have many.',
      'Tap an order to see its progress from placed to delivered.',
      'Once it ships you will see the courier, the Tracking ID and photos of the packed item.',
      'Tap "Track shipment" to open the courier\'s website.',
    ]),
    GuideTopic('Download an invoice', [
      'Open the order from "My orders".',
      'Tap the download icon at the top.',
    ]),
    GuideTopic('Order the same thing again', [
      'Tap "Reorder" on any order in "My orders".',
      'The items still on sale go into your cart. We tell you if something is sold out or needs its options chosen again.',
      'Check your cart and pay as usual.',
    ]),
    GuideTopic('Cancel an order', [
      'There is no cancel button in the app.',
      'Before the order is dispatched, write to $supportEmail with your order number and we will ask the creator to stop it.',
    ], note: 'An order cannot be cancelled after it is dispatched.'),
    GuideTopic(
      'If the creator rejects your order',
      [
        'You get a notification, and the reason is shown on the order.',
        'Your full payment, including the platform fee, is refunded to the way you paid.',
      ],
      note:
          'Refunds usually take 5 to 7 working days. Your bank may take a little longer to show it.',
    ),
    GuideTopic('If the item is damaged or wrong', [
      'Tell us within 24 hours of delivery. Open Account, then "Help & support", tap "Raise ticket" and choose the order.',
      'Take photos of the item and its packaging. You can email them to $supportEmail with your order number.',
      'Keep the packaging until we close the case.',
    ]),
    GuideTopic('Write a review', [
      'After the order is delivered, open the product page.',
      'Tap "Write a review", choose the stars, write a few words and tap "Submit review".',
      'Tap "Edit your review" later if you change your mind.',
    ]),
  ]),
  GuideSection('Account and help', Icons.person_outline, [
    GuideTopic('Notifications', [
      'Allow notifications when the phone asks, so you hear about your orders.',
      'Tap the bell on Home to see new products in categories you saved or bought from.',
    ]),
    GuideTopic('Change your name or phone number', [
      'Open Account, then "Account settings".',
      'Change the details and tap "Save profile". Your email cannot be changed.',
    ]),
    GuideTopic('Get help', [
      'Open Account, then "Help & support", and tap "Raise ticket".',
      'Choose an order or "Other", then describe the problem.',
      'Our team replies in the same chat.',
    ], note: 'You can also email $supportEmail.'),
    GuideTopic('Start selling with the same account', [
      'Open Account and tap "Make a creator account".',
      'Later, use "Switch to creator account" and "Switch to buyer account" to move between the two.',
    ]),
    GuideTopic('If your account is suspended', [
      'You will see a message with the reason when you sign in.',
      'If you think it is a mistake, write to $supportEmail.',
    ]),
    GuideTopic('Read our terms and privacy policy', [
      'Open Account, then "About MadeByHands".',
    ]),
    GuideTopic('Report or block someone', [
      'To report a product, open it and tap "Report this product" at the bottom.',
      'To report a review or a creator\'s store, tap its three dots.',
      'Use the same three dots to block the person. You stop seeing their products, store and reviews, and they are not told.',
      'To undo a block, open Account, then "Account settings", then "Blocked people".',
    ]),
    GuideTopic('Take a break or leave', [
      'Open Account, then "Account settings".',
      '"Deactivate Account" pauses your account. Sign in again to switch it back on.',
      '"Delete Account" hides your account and deletes it after 30 days. Sign in again before then to keep it.',
    ], note: 'You cannot do either while an order is in progress.'),
  ]),
];

const _creatorGuide = <GuideSection>[
  GuideSection('Setting up your studio', Icons.storefront_outlined, [
    GuideTopic('Create your creator profile', [
      'Choose "I am a Creator" when you join, or tap "Make a creator account" from your buyer account.',
      'Add your profile picture, studio name, address, state, short bio and creator story.',
      'Add exhibition pictures (up to 10), social links and a banner if you have them.',
      'Tap "Launch".',
    ]),
    GuideTopic('Get verified', [
      'You must be verified before you can add products.',
      'Tap "Get verified" in the checklist on your Dashboard, or in Profile.',
      'Fill in your details and add a recent photo of you and your PAN card or government ID.',
      'Agree to the Terms and Conditions and tap "Submit for verification".',
      'Your Dashboard shows when it is approved. If it is not approved, read the reason and submit again.',
    ], note: 'Only the MadeByHands team can see your documents.'),
    GuideTopic(
      'Add your payout details',
      [
        'Open Profile, then "Payout details".',
        'Enter your bank account, branch and IFSC code. You can add your UPI ID too.',
        'Add your PAN. It is needed before your first payout.',
        'Check everything carefully and save.',
      ],
      note:
          'You can list products without this, but you cannot be paid until it is filled in.',
    ),
    GuideTopic('Change your profile or banner', [
      'Open Profile, then "Edit creator profile".',
      'Under the banner, tap "Replace" to choose a new picture or "Remove" to delete it. Tapping the picture only previews it.',
      'Tap "Save".',
    ]),
    GuideTopic('Share your studio', [
      'On the Dashboard, tap the share icon to send your store link to anyone.',
    ]),
    GuideTopic('Find your way around', [
      'Dashboard: your sales numbers and verification status.',
      'Products: everything you have listed.',
      'Orders: new, active and closed orders.',
      'Earnings: what you have earned and been paid.',
      'Profile: your studio, payout details and account.',
    ]),
  ]),
  GuideSection('Your products', Icons.inventory_2_outlined, [
    GuideTopic(
      'Add a product',
      [
        'Open Products and tap "Add product".',
        'Add 2 to 6 clear photos.',
        'Fill in the name, description, price, stock, category (up to 2), materials and dimensions.',
        'Choose how long shipping takes, such as 5 days. For anything else, pick "Enter your custom timeline", type a number and choose days or months.',
        'For paintings, say whether it is framed and whether it is printed.',
        'Tap "Submit for review".',
      ],
      note:
          'If you go back before finishing, your work is saved on this phone and comes back when you open "Add product" again. Tap "Start over" for an empty form.',
    ),
    GuideTopic('Offer customisation', [
      'In the product form, choose "Yes" under "Is this product customizable?".',
      'Add up to 5 customisations, such as size or colour.',
      'For each one, list the options, the extra price (0 if free) and whether buyers pick one or several.',
    ]),
    GuideTopic('What happens after you submit', [
      'Pending: our team is checking it.',
      'Approved: buyers can see and buy it.',
      'Rejected: read the reason on the product, then choose "Edit & resubmit" from its menu.',
    ]),
    GuideTopic(
      'Change stock',
      [
        'Tap the three dots on the product and choose "Update stock".',
        'Enter how many you have. This does not need approval.',
      ],
      note:
          'Stock goes down by itself when someone buys. At 0 the product shows as out of stock.',
    ),
    GuideTopic(
      'Edit a product',
      [
        'Tap the three dots and choose "Edit (needs re-approval)".',
        'Make your changes and tap "Save & send for review".',
      ],
      note: 'Buyers cannot see the product again until the change is approved.',
    ),
    GuideTopic('Hide, share or delete a product', [
      '"Unpublish" hides it from buyers and "Publish" brings it back.',
      '"Share" sends its link to anyone.',
      '"Delete" removes it for good. You cannot delete a product that is in an order still in progress.',
    ]),
    GuideTopic('Find a product quickly', [
      'Use the search box in Products to search by name, category or material.',
      'Tap the sort icon to sort by name, price or date added.',
    ]),
  ]),
  GuideSection('Your orders', Icons.shopping_bag_outlined, [
    GuideTopic(
      'Accept or reject a new order',
      [
        'Open Orders. New orders are in the "New" tab.',
        'Tap "Accept" only if you can make and ship it, then confirm.',
        'Tap "Reject" if you cannot, and give the buyer a reason. The buyer gets a full refund and the stock goes back up.',
      ],
      note:
          'You cannot reject an order after accepting it. Please answer every new order within 24 hours.',
    ),
    GuideTopic(
      'Move an order forward',
      [
        'Open the order from the "Active" tab. The button at the bottom always shows the next step.',
        'Mark it as Processing while you prepare it.',
        'Pack it well, then mark it as In-Transit when you hand it to the courier.',
        'Mark it as Shipped, and as delivered only once the buyer has received it.',
      ],
      note:
          'The buyer is told when the order is confirmed, on its way and delivered. "Delivered" cannot be undone.',
    ),
    GuideTopic(
      'Add tracking details',
      [
        'When you mark an order as In-Transit, enter the Tracking ID twice.',
        'Choose the courier partner.',
        'Add 1 to 4 photos of the packed item, then tap "Confirm & Move to In-Transit".',
      ],
      note:
          'The buyer sees these photos. They protect you if there is a damage claim.',
    ),
    GuideTopic('Find an order or its details', [
      'Search in Orders by order number, buyer name, product or Tracking ID.',
      'Tap an order to see the buyer\'s phone, address and items.',
      'Tap "Buyer Invoice" or "Seller Invoice" to download an invoice.',
    ]),
  ]),
  GuideSection('Getting paid', Icons.payments_outlined, [
    GuideTopic('Understand your earnings', [
      'Awaiting delivery: orders that are paid but not delivered yet.',
      'Ready for payout: delivered, and waiting for us to pay you.',
      'Paid to you: money already sent.',
      'Search the list below by order number or product.',
    ]),
    GuideTopic('When and how you are paid', [
      'The buyer\'s payment is held until the order is delivered.',
      'We then send it to the account in your payout details, usually 3 working days after delivery.',
      'You get a notification when a payout is released.',
    ]),
    GuideTopic('Fees', [
      'The platform fee is paid by the buyer on top of your price. It is not taken from you.',
      'A commission is taken only on higher-value orders. You can see it on each order in Earnings.',
    ]),
  ]),
  GuideSection('Account and help', Icons.help_outline, [
    GuideTopic('Notifications', [
      'Allow notifications when the phone asks, so you do not miss an order.',
      'Tap the bell at the top to see updates about orders, products and payouts.',
      'Press and hold a notification to select and delete it.',
    ]),
    GuideTopic('Get help', [
      'Tap the question mark at the top of any tab, choose "Contact support", then tap "Raise ticket".',
      'Choose a product, an order or "Other", then describe the problem.',
      'Our team replies in the same chat.',
    ], note: 'You can also email $supportEmail.'),
    GuideTopic(
      'If you get a warning',
      [
        'First warning: read the reason and fix it within 24 hours.',
        'Second warning: your store and products are hidden and you cannot add products.',
        'If it is still not fixed, the account can be suspended.',
        'Tap the warning icon at the top left to read the reason again.',
      ],
      note:
          'If your products were hidden, publish them again yourself after the warning is cleared.',
    ),
    GuideTopic('Read our terms and privacy policy', [
      'Open Profile, then "Terms & conditions" or "Privacy policy".',
    ]),
    GuideTopic('Buy with the same account', [
      'Open Profile and tap "Make a buyer account" or "Switch to buyer account".',
    ]),
    GuideTopic('Take a break or leave', [
      '"Deactivate account" in Profile hides your studio and products. Sign in again to bring them back.',
      '"Delete account" hides your studio and deletes everything after 30 days. Sign in again before then to keep it.',
    ], note: 'You cannot do either while an order is in progress.'),
  ]),
];

const _adminGuide = <GuideSection>[
  GuideSection('The basics', Icons.dashboard_outlined, [
    GuideTopic('Find your way around', [
      'Open any section from the menu. On a phone, tap the menu icon at the top left. On a laptop the menu is always open.',
      'Tap the bell for new verifications, products, orders, support messages and reports. Tapping one opens the right section.',
      'Log out with the icon at the top right.',
    ]),
    GuideTopic('Manager or super admin', [
      'Managers handle verifications, products, categories, orders, users, support, reports, stories and announcements.',
      'Only super admins can open Payouts & Finance and Activity Logs, change fees, and give or remove admin access.',
      'Your role is shown at the top of the menu.',
    ]),
    GuideTopic(
      'Read the Overview',
      [
        'Platform status: users, creators, pending verifications and revenue.',
        'Visitors: how many people opened the website or app.',
        'Carts left behind: buyers who left items in their cart, who they are and whether a reminder was sent.',
        'Pull down to refresh.',
      ],
      note:
          'A cart counts as forgotten after a day with no change. Each one gets one automatic reminder at around 7 pm.',
    ),
  ]),
  GuideSection('Creators and products', Icons.verified_user_outlined, [
    GuideTopic(
      'Verify a creator',
      [
        'Open Verifications. New requests are in "Pending". Search by creator, studio or location.',
        'Tap "Review documents" and compare the photo, ID, name and address.',
        'Tap "Verify" if all is well, or "Reject" and write a reason the creator can act on.',
      ],
      note:
          'You can "Revoke" a verified creator later. Their products are then hidden from buyers.',
    ),
    GuideTopic('Approve or reject a product', [
      'Open Products. New ones are in "Pending". Search by product, creator or category.',
      'Open the product and check its photos, price, description and options. For an edited product, the old values are shown too.',
      'Approve it to put it on sale, or reject it with a reason.',
    ], note: 'You can also reject a live product. It is taken off sale at once.'),
    GuideTopic(
      'Manage categories',
      [
        'Open Categories to search, add or delete a category.',
        '"Reset to defaults" replaces the whole list with the original one.',
      ],
      note: 'Products keep their category even if you delete it from the list.',
    ),
  ]),
  GuideSection('Orders and money', Icons.receipt_long_outlined, [
    GuideTopic('Follow an order', [
      'Open Orders and use the tabs, or search by order ID.',
      'Open an order to see the items, payment, address, tracking and packed-item photos.',
      'Use the contact buttons to call or email the buyer or the seller.',
    ]),
    GuideTopic('Reject an order and refund', [
      'Open the order and tap "Reject & refund". This works only before it is dispatched.',
      'Write a reason. The buyer will see it.',
      'If the refund did not go through, tap "Retry refund".',
    ]),
    GuideTopic('Pay a creator (super admin)', [
      'Open Payouts & Finance. Delivered orders are under "Pending payouts". You can search by creator or order number.',
      'Open the payout to see the creator\'s bank or UPI details.',
      'Send the money yourself from your bank first.',
      'Then tap "Mark as paid". The creator is told, and it moves to "Payout history".',
    ], note: 'The app only records the payout. It does not send any money.'),
    GuideTopic('Change the fees (super admin)', [
      'Open Settings.',
      'Tap "Change" next to the flat platform fee, the commission or the commission threshold.',
    ], note: 'New fees apply to new orders only.'),
  ]),
  GuideSection('People and support', Icons.people_outline, [
    GuideTopic('Find a user', [
      'Open Users and choose the Buyers or Creators tab.',
      'Search by name, email or phone.',
      'Tap the three dots and choose "View profile" to see more.',
    ], note: '"Deactivated by the user" means they paused their own account.'),
    GuideTopic(
      'Warn or suspend someone',
      [
        'Tap the three dots next to the person.',
        'For a creator, "Start staged warnings" sends a first warning. The second hides their store. The third suspends the account.',
        '"Suspend immediately" skips the warnings. Use it only for serious cases.',
        'Always write a clear reason. The person can read it.',
        '"Clear warning" or "Reinstate user" undoes it.',
      ],
      note:
          'After you clear it, the creator must publish the hidden products again.',
    ),
    GuideTopic('Answer support tickets', [
      'Open Support, search by name or order number if you need to, and tap a ticket to reply in the chat.',
      'When the problem is solved, tap the tick at the top to mark it as resolved.',
    ]),
    GuideTopic('Deal with a report', [
      'Open Reports to see reviews, products and creators people reported.',
      '"Remove review" deletes a bad review. "Open Products" and "Open Users" take you to where you can reject a product or warn someone.',
      'When you are done, tap "Mark as resolved".',
    ], note: 'Check reports every day. Google Play expects them to be acted on.'),
    GuideTopic('Give someone admin access (super admin)', [
      'Ask the person to sign in to the app once.',
      'Open Settings, then "Admins & managers", then "Grant access".',
      'Enter their email and choose Manager or Super admin.',
      'Use the menu next to a person to change or remove their access.',
    ]),
  ]),
  GuideSection('Content and records', Icons.campaign_outlined, [
    GuideTopic('Publish a story or fact', [
      'Open Stories & Facts, tap "New entry" and add a picture, title and text. Use the search box to find an older one.',
      'Keep "Visible to everyone" on to show it on every home screen.',
      'If you leave before finishing a new entry, it is kept as a draft. Tap it to carry on.',
    ]),
    GuideTopic(
      'Send an announcement',
      [
        'Open Announcements, write a short title and message, and tap "Send to everyone".',
      ],
      note:
          'It goes to every phone that has the app and to everyone\'s notifications, and cannot be taken back. Read it twice first.',
    ),
    GuideTopic('See who changed what (super admin)', [
      'Open Activity Logs to see what admins and managers changed, and when.',
      'Search, or filter by category.',
    ]),
  ]),
];
