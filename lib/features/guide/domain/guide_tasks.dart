import 'package:flutter/material.dart';
import 'package:madebyhands/features/guide/domain/guide_actions.dart';
import 'package:madebyhands/features/guide/domain/guide_content.dart';

/// The picture guides on the Help page: common jobs, each as a few steps with
/// a small drawing of the screen. Like the rest of the guide, button names
/// are written as they appear in the app.
class GuideTask {
  final String title;
  final IconData icon;
  final List<GuideStep> steps;
  final GuideDestination? destination;

  const GuideTask(this.title, this.icon, this.steps, {this.destination});

  bool matches(String needle) =>
      title.toLowerCase().contains(needle) ||
      steps.any((step) => step.text.toLowerCase().contains(needle));
}

class GuideStep {
  final String text;
  final Sketch sketch;

  const GuideStep(this.text, this.sketch);
}

/// A drawing of one screen: a title, a few rows, and optionally the bottom
/// tabs with one of them selected. Rows marked `hot` are what to tap.
class Sketch {
  final String title;
  final List<SketchItem> items;

  /// Selected bottom tab, or null for a screen without tabs.
  final int? tab;

  const Sketch(this.title, this.items, {this.tab});
}

sealed class SketchItem {
  final bool hot;
  const SketchItem({this.hot = false});
}

class SketchField extends SketchItem {
  final String label;
  final IconData? icon;
  const SketchField(this.label, {this.icon, super.hot});
}

class SketchRow extends SketchItem {
  final IconData icon;
  final String label;
  final IconData? trailing;
  const SketchRow(this.icon, this.label, {this.trailing, super.hot});
}

class SketchButton extends SketchItem {
  final String label;
  final bool outlined;
  const SketchButton(this.label, {this.outlined = false, super.hot});
}

class SketchPhotos extends SketchItem {
  final int count;
  const SketchPhotos(this.count, {super.hot});
}

class SketchChips extends SketchItem {
  final List<String> labels;
  final int selected;
  const SketchChips(this.labels, {this.selected = 0, super.hot});
}

class SketchProgress extends SketchItem {
  final List<String> labels;
  final int done;
  const SketchProgress(this.labels, this.done, {super.hot});
}

class SketchStars extends SketchItem {
  const SketchStars({super.hot});
}

class SketchNote extends SketchItem {
  final String text;
  const SketchNote(this.text);
}

List<GuideTask> tasksFor(GuideAudience audience) => switch (audience) {
  GuideAudience.buyer => _buyerTasks,
  GuideAudience.creator => _creatorTasks,
  GuideAudience.admin => _adminTasks,
};

List<GuideTask> searchTasks(GuideAudience audience, String query) {
  final needle = query.trim().toLowerCase();
  return tasksFor(audience).where((task) => task.matches(needle)).toList();
}

const _progress = ['Placed', 'Confirmed', 'Dispatched', 'Delivered'];

const _buyerTasks = <GuideTask>[
  GuideTask('Find something you like', Icons.search, [
    GuideStep(
      'Tap "Shop" at the bottom, then type a product, category or creator.',
      Sketch('Explore handmade', [
        SketchField('Search products...', icon: Icons.search, hot: true),
        SketchPhotos(2),
        SketchPhotos(2),
      ], tab: 1),
    ),
    GuideStep(
      'Tap "Sort" to order by price, or "Filter" to choose a price range and category. Tap "Creators" to visit a creator\'s store.',
      Sketch('Explore handmade', [
        SketchField('Search products...', icon: Icons.search),
        SketchChips(['Sort', 'Filter', 'In stock'], selected: -1, hot: true),
        SketchPhotos(2),
      ], tab: 1),
    ),
    GuideStep(
      'Tap the heart to keep a product in your Wishlist. We also tell you about new products in the same category.',
      Sketch('Product details', [
        SketchPhotos(1),
        SketchRow(
          Icons.palette_outlined,
          'Clay vase',
          trailing: Icons.favorite,
          hot: true,
        ),
      ]),
    ),
  ], destination: GuideDestination.shop),
  GuideTask('Buy a product', Icons.shopping_bag_outlined, [
    GuideStep(
      'Open the product. If it can be customised, pick what you want first.',
      Sketch('Product details', [
        SketchPhotos(1),
        SketchNote('Customize this product'),
        SketchChips(['Small', 'Large', 'Red'], selected: 1, hot: true),
      ]),
    ),
    GuideStep(
      'Tap "Add to cart" to keep shopping, or "Buy now" to pay straight away.',
      Sketch('Product details', [
        SketchPhotos(1),
        SketchButton('Add to cart', outlined: true, hot: true),
        SketchButton('Buy now', hot: true),
      ]),
    ),
    GuideStep(
      'In your cart, change the quantity if you need to, then tap "Review and place order".',
      Sketch('Your cart', [
        SketchRow(Icons.palette_outlined, 'Clay vase   − 1 +'),
        SketchRow(Icons.receipt_long_outlined, 'Subtotal'),
        SketchButton('Review and place order', hot: true),
      ], tab: 3),
    ),
    GuideStep(
      'Choose your address and tap "Pay securely". Pay by UPI, card or net banking, and stay on the screen until the order is confirmed.',
      Sketch('Checkout', [
        SketchRow(
          Icons.location_on_outlined,
          'Home',
          trailing: Icons.check_circle,
        ),
        SketchRow(Icons.lock_outline, 'Razorpay Checkout'),
        SketchButton('Pay securely', hot: true),
      ]),
    ),
  ], destination: GuideDestination.shop),
  GuideTask('Track my order', Icons.local_shipping_outlined, [
    GuideStep(
      'Tap "Account" at the bottom, then "My orders".',
      Sketch('Your profile', [
        SketchRow(Icons.manage_accounts_outlined, 'Account settings'),
        SketchRow(Icons.receipt_long_outlined, 'My orders', hot: true),
        SketchRow(Icons.location_on_outlined, 'Saved addresses'),
      ], tab: 4),
    ),
    GuideStep(
      'Tap your order to see how far it has got.',
      Sketch('Order details', [
        SketchProgress(_progress, 2, hot: true),
        SketchRow(Icons.palette_outlined, 'Clay vase'),
      ]),
    ),
    GuideStep(
      'Once it ships, you see the Tracking ID and photos of the packed item. Tap "Track shipment" for the courier\'s page.',
      Sketch('Order details', [
        SketchProgress(_progress, 2),
        SketchRow(Icons.tag, 'Tracking ID'),
        SketchButton('Track shipment', hot: true),
        SketchPhotos(3),
      ]),
    ),
  ], destination: GuideDestination.buyerOrders),
  GuideTask('Order it again', Icons.replay, [
    GuideStep(
      'Open "My orders" and tap "Reorder" on the order you want again.',
      Sketch('My orders', [
        SketchRow(Icons.receipt_long_outlined, 'Order #A1B2C3D4'),
        SketchButton('Reorder', outlined: true, hot: true),
      ]),
    ),
    GuideStep(
      'The items that are still on sale go into your cart. Check them and pay as usual.',
      Sketch('Your cart', [
        SketchRow(Icons.palette_outlined, 'Clay vase   − 1 +'),
        SketchButton('Review and place order', hot: true),
      ], tab: 3),
    ),
  ], destination: GuideDestination.buyerOrders),
  GuideTask('Save my address', Icons.location_on_outlined, [
    GuideStep(
      'Open "Account", then "Saved addresses", and tap "Add address".',
      Sketch('Saved addresses', [
        SketchRow(Icons.home_outlined, 'Home', trailing: Icons.more_vert),
        SketchButton('Add address', hot: true),
      ]),
    ),
    GuideStep(
      'Type your PIN code and the city and state fill in for you. Or tap "Use my current location".',
      Sketch('Add address', [
        SketchButton('Use my current location', outlined: true, hot: true),
        SketchField('PIN code', hot: true),
        SketchField('City and state'),
        SketchField('Address line'),
      ]),
    ),
    GuideStep(
      'Check the details and tap "Save address".',
      Sketch('Add address', [
        SketchField('Your name'),
        SketchField('Mobile number'),
        SketchRow(Icons.check_box_outlined, 'Make this my default'),
        SketchButton('Save address', hot: true),
      ]),
    ),
  ], destination: GuideDestination.addresses),
  GuideTask('Damaged item or refund', Icons.assignment_return_outlined, [
    GuideStep(
      'Item damaged or wrong? Take photos of it and the packaging, and tell us within 24 hours of delivery.',
      Sketch('Your parcel', [
        SketchPhotos(3, hot: true),
        SketchNote('Keep the packaging'),
      ]),
    ),
    GuideStep(
      'Open "Account", then "Help & support". Tap "Raise ticket" and choose your order.',
      Sketch('Help & support', [
        SketchRow(Icons.receipt_long_outlined, 'Order related', hot: true),
        SketchRow(Icons.help_outline, 'Other'),
        SketchButton('Raise ticket', hot: true),
      ]),
    ),
    GuideStep(
      'Want to cancel? Do the same before the order is dispatched. After that it cannot be cancelled.',
      Sketch('Order details', [
        SketchProgress(_progress, 1, hot: true),
        SketchNote('Before "Dispatched" only'),
      ]),
    ),
    GuideStep(
      'If a creator rejects your order, you get all your money back without asking.',
      Sketch('Order details', [
        SketchRow(Icons.cancel_outlined, 'Order rejected by the creator'),
        SketchRow(
          Icons.currency_rupee,
          'Full refund',
          trailing: Icons.check_circle,
        ),
      ]),
    ),
  ], destination: GuideDestination.buyerSupport),
  GuideTask('Write a review', Icons.star_outline, [
    GuideStep(
      'After your order is delivered, open the product and tap "Write a review".',
      Sketch('Product details', [
        SketchPhotos(1),
        SketchNote('Reviews & ratings'),
        SketchButton('Write a review', outlined: true, hot: true),
      ]),
    ),
    GuideStep(
      'Choose the stars, write a few words and tap "Submit review".',
      Sketch('Your review', [
        SketchStars(hot: true),
        SketchField('What did you like?'),
        SketchButton('Submit review', hot: true),
      ]),
    ),
  ], destination: GuideDestination.buyerOrders),
  GuideTask('Start selling', Icons.storefront_outlined, [
    GuideStep(
      'Open "Account" and tap "Make a creator account".',
      Sketch('Your profile', [
        SketchRow(Icons.support_agent_outlined, 'Help & support'),
        SketchRow(Icons.info_outline, 'About MadeByHands'),
        SketchButton('Make a creator account', hot: true),
      ], tab: 4),
    ),
    GuideStep(
      'Set up your studio. You can move between buying and selling any time with the same account.',
      Sketch('Creator Onboarding', [
        SketchField('Studio name'),
        SketchField('Your creator story'),
        SketchButton('Launch', hot: true),
      ]),
    ),
  ], destination: GuideDestination.buyerProfile),
];

const _creatorTasks = <GuideTask>[
  GuideTask('Get verified', Icons.verified_user_outlined, [
    GuideStep(
      'Open "Profile" and tap "Get verified". You need this before you can add products.',
      Sketch('My Profile', [
        SketchRow(Icons.edit_outlined, 'Edit creator profile'),
        SketchRow(Icons.verified_user_outlined, 'Get verified', hot: true),
        SketchRow(Icons.account_balance_outlined, 'Payout details'),
      ], tab: 4),
    ),
    GuideStep(
      'Add a clear photo of you and of your PAN card or government ID. Only our team can see them.',
      Sketch('Creator verification', [
        SketchField('Full name (as on your ID)'),
        SketchRow(Icons.face_outlined, 'Recent photo of you', hot: true),
        SketchRow(Icons.badge_outlined, 'PAN card / ID', hot: true),
      ]),
    ),
    GuideStep(
      'Agree to the terms and tap "Submit for verification". Your Dashboard shows when it is approved.',
      Sketch('Creator verification', [
        SketchRow(Icons.check_box_outlined, 'I agree to the terms'),
        SketchButton('Submit for verification', hot: true),
      ]),
    ),
  ], destination: GuideDestination.verification),
  GuideTask('Add a product', Icons.add_box_outlined, [
    GuideStep(
      'Open "Products" and tap "Add product".',
      Sketch('My Products', [
        SketchField('Search your products', icon: Icons.search),
        SketchChips(['Approved', 'Pending', 'Rejected']),
        SketchButton('+ Add product', hot: true),
      ], tab: 1),
    ),
    GuideStep(
      'Add 2 to 6 clear photos in good light.',
      Sketch('Add new product', [
        SketchPhotos(3, hot: true),
        SketchNote('2 to 6 photos'),
      ]),
    ),
    GuideStep(
      'Fill in the name, price, stock, category, materials, size and shipping time. Choose "Yes" under customisation if buyers can pick a size, colour or anything else.',
      Sketch('Add new product', [
        SketchField('Product name'),
        SketchField('Price (₹)'),
        SketchField('Stock'),
        SketchChips(['Customise: No', 'Yes'], selected: 1),
      ]),
    ),
    GuideStep(
      'Tap "Submit for review". If you leave early, your work is saved and comes back next time.',
      Sketch('Add new product', [
        SketchField('Shipping timeline'),
        SketchButton('Submit for review', hot: true),
      ]),
    ),
    GuideStep(
      'We check it, and it moves to "Approved" when buyers can see it. If it is rejected, read the reason, fix it and send it again.',
      Sketch('My Products', [
        SketchChips(['Approved', 'Pending', 'Rejected'], hot: true),
        SketchRow(
          Icons.palette_outlined,
          'Clay vase',
          trailing: Icons.check_circle,
        ),
      ], tab: 1),
    ),
  ], destination: GuideDestination.addProduct),
  GuideTask('Accept an order', Icons.shopping_bag_outlined, [
    GuideStep(
      'A new order sends you a notification. Open "Orders" to see it under "New".',
      Sketch('Manage Orders', [
        SketchChips(['New (1)', 'Active', 'Closed'], hot: true),
        SketchRow(Icons.receipt_long_outlined, 'Order #A1B2C3D4'),
      ], tab: 2),
    ),
    GuideStep(
      'Tap "Accept" if you can make and ship it. You cannot reject it after that.',
      Sketch('Manage Orders', [
        SketchRow(Icons.receipt_long_outlined, 'Order #A1B2C3D4'),
        SketchButton('Reject', outlined: true),
        SketchButton('Accept', hot: true),
      ], tab: 2),
    ),
    GuideStep(
      'If you cannot make it, tap "Reject" and give a reason. The buyer gets a full refund. Please answer within 24 hours.',
      Sketch('Reject order', [
        SketchField('Reason for the buyer', hot: true),
        SketchButton('Reject & refund'),
      ]),
    ),
  ], destination: GuideDestination.creatorOrders),
  GuideTask('Ship an order', Icons.local_shipping_outlined, [
    GuideStep(
      'Open the order under "Active". The button at the bottom is always the next step.',
      Sketch('Order #A1B2C3D4', [
        SketchRow(Icons.person_outline, 'Buyer name and address'),
        SketchRow(Icons.palette_outlined, 'Clay vase × 1'),
        SketchButton('Mark as Processing', hot: true),
      ]),
    ),
    GuideStep(
      'Pack it well and take 1 to 4 photos of the packed item. They protect you if there is a damage claim.',
      Sketch('Move to In-Transit', [
        SketchPhotos(3, hot: true),
        SketchNote('Photos of the packed item'),
      ]),
    ),
    GuideStep(
      'Enter the Tracking ID twice, choose the courier and confirm.',
      Sketch('Move to In-Transit', [
        SketchField('Tracking ID', hot: true),
        SketchField('Courier partner', icon: Icons.arrow_drop_down, hot: true),
        SketchButton('Confirm & Move to In-Transit'),
      ]),
    ),
    GuideStep(
      'Tap "Mark as delivered" only after the buyer has received it. You are paid after this.',
      Sketch('Order #A1B2C3D4', [
        SketchRow(Icons.tag, 'Tracking ID'),
        SketchButton('Mark as delivered', hot: true),
      ]),
    ),
  ], destination: GuideDestination.creatorOrders),
  GuideTask('Get paid', Icons.payments_outlined, [
    GuideStep(
      'Open "Profile", then "Payout details". Add your bank account, IFSC code and PAN.',
      Sketch('Payout details', [
        SketchField('Account number', hot: true),
        SketchField('IFSC code', hot: true),
        SketchField('PAN number'),
        SketchField('UPI ID (optional)'),
      ]),
    ),
    GuideStep(
      'We hold the buyer\'s money until the order is delivered. Then it shows as "Ready for payout".',
      Sketch('Earnings', [
        SketchRow(
          Icons.account_balance_wallet_outlined,
          'Ready for payout',
          hot: true,
        ),
        SketchRow(Icons.local_shipping_outlined, 'Awaiting delivery'),
        SketchRow(Icons.check_circle_outline, 'Paid to you'),
      ], tab: 3),
    ),
    GuideStep(
      'We send it to your account, usually 3 working days after delivery, and tell you when it is done.',
      Sketch('Earnings', [
        SketchRow(Icons.account_balance_wallet_outlined, 'Ready for payout'),
        SketchRow(Icons.check_circle_outline, 'Paid to you', hot: true),
      ], tab: 3),
    ),
  ], destination: GuideDestination.earnings),
  GuideTask('Change a product', Icons.edit_outlined, [
    GuideStep(
      'In "Products", tap the three dots on the product.',
      Sketch('My Products', [
        SketchRow(
          Icons.palette_outlined,
          'Clay vase',
          trailing: Icons.more_vert,
          hot: true,
        ),
        SketchRow(
          Icons.palette_outlined,
          'Wall plate',
          trailing: Icons.more_vert,
        ),
      ], tab: 1),
    ),
    GuideStep(
      '"Update stock" and "Unpublish" work at once. "Edit" hides the product until we approve the change.',
      Sketch('Product actions', [
        SketchRow(Icons.edit_outlined, 'Edit (needs re-approval)'),
        SketchRow(Icons.inventory_2_outlined, 'Update stock', hot: true),
        SketchRow(Icons.visibility_off_outlined, 'Unpublish', hot: true),
        SketchRow(Icons.share_outlined, 'Share'),
      ]),
    ),
  ], destination: GuideDestination.products),
  GuideTask('Share my studio', Icons.share_outlined, [
    GuideStep(
      'On your Dashboard, tap the share icon to send your store link to anyone, on WhatsApp or anywhere else.',
      Sketch('Artisan Dashboard', [
        SketchPhotos(1),
        SketchRow(
          Icons.storefront_outlined,
          'Your studio',
          trailing: Icons.share_outlined,
          hot: true,
        ),
      ], tab: 0),
    ),
    GuideStep(
      'To share one product, use "Share" under its three dots in "Products".',
      Sketch('My Products', [
        SketchRow(
          Icons.palette_outlined,
          'Clay vase',
          trailing: Icons.more_vert,
        ),
        SketchRow(Icons.share_outlined, 'Share', hot: true),
      ], tab: 1),
    ),
  ], destination: GuideDestination.creatorHome),
  GuideTask('Ask for help', Icons.support_agent_outlined, [
    GuideStep(
      'Tap the question mark at the top of any tab and choose "Contact support".',
      Sketch('Artisan Dashboard', [
        SketchRow(Icons.menu_book_outlined, 'How to use the app'),
        SketchRow(Icons.support_agent_outlined, 'Contact support', hot: true),
      ], tab: 0),
    ),
    GuideStep(
      'Tap "Raise ticket", choose a product, an order or "Other", and tell us what is wrong. We reply in the same chat.',
      Sketch('Help & support', [
        SketchRow(Icons.inventory_2_outlined, 'Product related'),
        SketchRow(Icons.receipt_long_outlined, 'Order related'),
        SketchRow(Icons.help_outline, 'Other'),
        SketchButton('Raise ticket', hot: true),
      ]),
    ),
  ], destination: GuideDestination.creatorSupport),
];

const _adminTasks = <GuideTask>[
  GuideTask('Verify a creator', Icons.verified_user_outlined, [
    GuideStep(
      'Open "Verifications" from the menu and tap "Review documents".',
      Sketch('Creator Verifications', [
        SketchChips(['Pending', 'Verified', 'Rejected']),
        SketchRow(Icons.person_outline, 'New creator'),
        SketchButton('Review documents', outlined: true, hot: true),
      ]),
    ),
    GuideStep(
      'Check that the photo, ID and name match. Then tap "Verify", or "Reject" with a clear reason.',
      Sketch('Verification documents', [
        SketchPhotos(2),
        SketchButton('Reject', outlined: true, hot: true),
        SketchButton('Verify', hot: true),
      ]),
    ),
  ], destination: GuideDestination.adminVerifications),
  GuideTask('Approve a product', Icons.shopping_bag_outlined, [
    GuideStep(
      'Open "Products" from the menu. New ones are under "Pending".',
      Sketch('Product Approvals', [
        SketchChips(['Pending', 'Approved', 'Rejected'], hot: true),
        SketchRow(Icons.palette_outlined, 'Clay vase'),
      ]),
    ),
    GuideStep(
      'Check the photos, price and description. Approve it to put it on sale, or reject it with a reason.',
      Sketch('Product Review', [
        SketchPhotos(3),
        SketchButton('Reject', outlined: true, hot: true),
        SketchButton('Approve & publish', hot: true),
      ]),
    ),
  ], destination: GuideDestination.adminProducts),
  GuideTask('Refund an order', Icons.currency_rupee, [
    GuideStep(
      'Open "Orders" and search by order ID.',
      Sketch('Orders', [
        SketchField('Search by order ID', icon: Icons.search, hot: true),
        SketchRow(Icons.receipt_long_outlined, 'Order #A1B2C3D4'),
      ]),
    ),
    GuideStep(
      'Open it, tap "Reject & refund" and write a reason. This works only before the order is dispatched.',
      Sketch('Order #A1B2C3D4', [
        SketchField('Reason (shown to the buyer)'),
        SketchButton('Reject & refund', hot: true),
      ]),
    ),
    GuideStep(
      'If the refund did not go through, a "Retry refund" button appears on the order.',
      Sketch('Order #A1B2C3D4', [
        SketchRow(Icons.error_outline, 'Refund not completed yet'),
        SketchButton('Retry refund', hot: true),
      ]),
    ),
  ], destination: GuideDestination.adminOrders),
  GuideTask('Pay a creator', Icons.account_balance_wallet_outlined, [
    GuideStep(
      'Super admins only. Open "Payouts & Finance". Delivered orders wait under "Pending payouts".',
      Sketch('Payouts & Finance', [
        SketchChips(['Pending payouts', 'History'], hot: true),
        SketchRow(Icons.person_outline, 'Creator   ₹950'),
      ]),
    ),
    GuideStep(
      'Open the payout, copy the bank or UPI details, and send the money from your own bank. The app does not send it.',
      Sketch('Release creator payout', [
        SketchRow(
          Icons.account_balance_outlined,
          'Account no.',
          trailing: Icons.copy,
          hot: true,
        ),
        SketchRow(Icons.tag, 'IFSC', trailing: Icons.copy, hot: true),
      ]),
    ),
    GuideStep(
      'After sending the money, tap "Mark as paid". The creator is told.',
      Sketch('Release creator payout', [
        SketchRow(
          Icons.account_balance_outlined,
          'Account no.',
          trailing: Icons.copy,
        ),
        SketchButton('Mark as paid', hot: true),
      ]),
    ),
  ], destination: GuideDestination.adminFinance),
  GuideTask('Answer a support ticket', Icons.support_agent_outlined, [
    GuideStep(
      'Open "Support", tap a ticket and reply in the chat.',
      Sketch('Support Tickets', [
        SketchRow(
          Icons.chat_bubble_outline,
          'Need help with my order',
          hot: true,
        ),
        SketchField('Type a message', icon: Icons.send),
      ]),
    ),
    GuideStep(
      'When it is solved, tap the tick at the top to mark it as resolved.',
      Sketch('Support ticket', [
        SketchRow(
          Icons.chat_bubble_outline,
          'Thank you!',
          trailing: Icons.check_circle_outline,
          hot: true,
        ),
      ]),
    ),
  ], destination: GuideDestination.adminSupport),
  GuideTask('Handle a report', Icons.flag_outlined, [
    GuideStep(
      'Open "Reports". New ones are at the top, with the reason and who sent them.',
      Sketch('Reports', [
        SketchField('Search reports', icon: Icons.search),
        SketchRow(Icons.flag_outlined, 'Review · Spam', hot: true),
      ]),
    ),
    GuideStep(
      'Remove a bad review here. For a product or a person, open Products or Users and reject the product or send a warning.',
      Sketch('Reports', [
        SketchButton('Remove review', outlined: true, hot: true),
        SketchButton('Open Users', outlined: true),
      ]),
    ),
    GuideStep(
      'Tap "Mark as resolved" when you are done.',
      Sketch('Reports', [SketchButton('Mark as resolved', hot: true)]),
    ),
  ], destination: GuideDestination.adminReports),
  GuideTask('Warn or suspend a user', Icons.gavel_outlined, [
    GuideStep(
      'Open "Users", find the person and tap the three dots.',
      Sketch('Users', [
        SketchField('Search by name, email or phone', icon: Icons.search),
        SketchRow(
          Icons.person_outline,
          'Creator',
          trailing: Icons.more_vert,
          hot: true,
        ),
      ]),
    ),
    GuideStep(
      'For creators, start with a warning. The second warning hides their store and the third suspends the account. Always write a clear reason.',
      Sketch('Actions', [
        SketchRow(
          Icons.warning_amber_rounded,
          'Start staged warnings',
          hot: true,
        ),
        SketchRow(Icons.block, 'Suspend immediately'),
      ]),
    ),
    GuideStep(
      '"Clear warning" or "Reinstate user" undoes it. The creator then publishes the hidden products again.',
      Sketch('Actions', [
        SketchRow(Icons.check_circle_outline, 'Clear warning', hot: true),
        SketchRow(Icons.person_add_alt, 'Reinstate user', hot: true),
      ]),
    ),
  ], destination: GuideDestination.adminUsers),
  GuideTask('Send an announcement', Icons.campaign_outlined, [
    GuideStep(
      'Open "Announcements" and write a short title and message.',
      Sketch('Announcements', [
        SketchField('Title', hot: true),
        SketchField('Message', hot: true),
        SketchButton('Send to everyone'),
      ]),
    ),
    GuideStep(
      'Read it again, then tap "Send to everyone". It reaches every phone with the app and cannot be taken back.',
      Sketch('Announcements', [
        SketchField('Diwali collection is live'),
        SketchButton('Send to everyone', hot: true),
      ]),
    ),
  ], destination: GuideDestination.adminAnnouncements),
  GuideTask('Publish a story', Icons.auto_stories_outlined, [
    GuideStep(
      'Open "Stories & Facts" and tap "New entry".',
      Sketch('Stories & Facts', [
        SketchRow(Icons.auto_stories_outlined, 'Madhubani art'),
        SketchButton('+ New entry', hot: true),
      ]),
    ),
    GuideStep(
      'Add a picture, a title and the text. Keep "Visible to everyone" on to show it on every home screen.',
      Sketch('New entry', [
        SketchPhotos(1, hot: true),
        SketchField('Title'),
        SketchField('Text'),
        SketchRow(Icons.toggle_on_outlined, 'Visible to everyone'),
      ]),
    ),
  ], destination: GuideDestination.adminStories),
  GuideTask('Change fees or access', Icons.settings_outlined, [
    GuideStep(
      'Super admins only. Open "Settings" and tap "Change" next to a fee. New fees apply to new orders only.',
      Sketch('Admin Settings', [
        SketchRow(Icons.percent, 'Flat platform fee', hot: true),
        SketchRow(Icons.percent, 'Commission'),
        SketchRow(Icons.people_outline, 'Admins & managers'),
      ]),
    ),
    GuideStep(
      'To add a teammate, open "Admins & managers" and tap "Grant access". They must have signed in to the app once.',
      Sketch('Admins & managers', [
        SketchRow(Icons.person_outline, 'Manager', trailing: Icons.more_vert),
        SketchButton('Grant access', hot: true),
      ]),
    ),
  ], destination: GuideDestination.adminSettings),
];
