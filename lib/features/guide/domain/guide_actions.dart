import 'package:flutter/foundation.dart';
import 'package:madebyhands/features/guide/domain/guide_content.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Screens the guide's "Take me there" button can open. The dashboard of the
/// matching role listens to [guideRequests] and does the opening.
enum GuideDestination {
  shop(GuideAudience.buyer),
  wishlist(GuideAudience.buyer),
  cart(GuideAudience.buyer),
  buyerProfile(GuideAudience.buyer),
  buyerOrders(GuideAudience.buyer),
  addresses(GuideAudience.buyer),
  buyerSupport(GuideAudience.buyer),

  verification(GuideAudience.creator),
  payoutDetails(GuideAudience.creator),
  addProduct(GuideAudience.creator),
  products(GuideAudience.creator),
  creatorOrders(GuideAudience.creator),
  earnings(GuideAudience.creator),
  creatorHome(GuideAudience.creator),
  creatorSupport(GuideAudience.creator),

  // The number is the section's position in the admin menu.
  adminVerifications(GuideAudience.admin, 1),
  adminProducts(GuideAudience.admin, 2),
  adminOrders(GuideAudience.admin, 4),
  adminUsers(GuideAudience.admin, 5),
  adminSupport(GuideAudience.admin, 6),
  adminFinance(GuideAudience.admin, 7),
  adminSettings(GuideAudience.admin, 8),
  adminStories(GuideAudience.admin, 10),
  adminAnnouncements(GuideAudience.admin, 11),
  adminReports(GuideAudience.admin, 12);

  final GuideAudience audience;
  final int adminSection;
  const GuideDestination(this.audience, [this.adminSection = 0]);
}

/// The screen the guide asked to open. The dashboard resets it to null once
/// it has been handled.
final ValueNotifier<GuideDestination?> guideRequests =
    ValueNotifier<GuideDestination?>(null);

/// Goes up by one each time someone asks to see the tour again.
final ValueNotifier<int> tourReplays = ValueNotifier<int>(0);

/// Remembers, on this device, which tours and tips have already been shown.
abstract final class GuideMemory {
  static String _key(String id) => 'guide_seen_$id';

  /// Treats a storage problem as "seen", so nobody is shown a tip forever.
  static Future<bool> isSeen(String id) async {
    try {
      final preferences = await SharedPreferences.getInstance();
      return preferences.getBool(_key(id)) ?? false;
    } catch (_) {
      return true;
    }
  }

  static Future<void> markSeen(String id) async {
    try {
      final preferences = await SharedPreferences.getInstance();
      await preferences.setBool(_key(id), true);
    } catch (_) {
      // The tip may come back next time; nothing else depends on this.
    }
  }
}
