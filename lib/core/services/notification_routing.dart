import 'package:flutter/foundation.dart';

/// Where a tapped notification should take each kind of user. Keeping the
/// rules in one place means the push-tap handler and the in-app bell can never
/// disagree about where a notification leads.

/// Position of the Cart tab in the buyer's bottom navigation.
const int buyerCartTabIndex = 3;

/// Admin dashboard section for a notification [category], or null when the
/// notification has no screen of its own.
int? adminSectionForCategory(String? category) => switch (category) {
  'creator_verification' || 'verification' => 1,
  'product_submission' || 'product_approval' || 'product' => 2,
  'order_rejected' || 'order' => 4,
  'support_ticket' ||
  'support' ||
  'support_reply' ||
  'support_resolved' => 6,
  'content_report' => 12,
  _ => null,
};

/// Screens a tapped push can open for a buyer.
enum BuyerTapTarget { cart, notifications }

/// The buyer screen for a notification [category], or null for ones that open
/// nothing (announcements).
BuyerTapTarget? buyerTargetForCategory(String? category) => switch (category) {
  'announcement' => null,
  'cart' => BuyerTapTarget.cart,
  _ => BuyerTapTarget.notifications,
};

/// Hands a tapped push to the buyer dashboard. A value set before the
/// dashboard exists (the app was opened by the tap) is picked up as soon as
/// the dashboard starts listening; the dashboard resets it to null once used.
final ValueNotifier<BuyerTapTarget?> buyerTapRequests =
    ValueNotifier<BuyerTapTarget?>(null);
