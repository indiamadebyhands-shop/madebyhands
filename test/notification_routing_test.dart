import 'package:flutter_test/flutter_test.dart';
import 'package:madebyhands/core/services/notification_routing.dart';

void main() {
  group('adminSectionForCategory', () {
    test('sends each kind of alert to its admin section', () {
      expect(adminSectionForCategory('creator_verification'), 1);
      expect(adminSectionForCategory('verification'), 1);
      expect(adminSectionForCategory('product_submission'), 2);
      expect(adminSectionForCategory('product'), 2);
      expect(adminSectionForCategory('order'), 4);
      expect(adminSectionForCategory('order_rejected'), 4);
      expect(adminSectionForCategory('support_ticket'), 6);
      expect(adminSectionForCategory('support_reply'), 6);
    });

    test('has no section for announcements, unknown or missing categories', () {
      expect(adminSectionForCategory('announcement'), isNull);
      expect(adminSectionForCategory('general'), isNull);
      expect(adminSectionForCategory(null), isNull);
    });
  });

  group('buyerTargetForCategory', () {
    test('cart reminders open the cart', () {
      expect(buyerTargetForCategory('cart'), BuyerTapTarget.cart);
    });

    test('announcements open nothing', () {
      expect(buyerTargetForCategory('announcement'), isNull);
    });

    test('everything else opens the notifications list', () {
      expect(buyerTargetForCategory('order'), BuyerTapTarget.notifications);
      expect(
        buyerTargetForCategory('support_reply'),
        BuyerTapTarget.notifications,
      );
      expect(buyerTargetForCategory(null), BuyerTapTarget.notifications);
    });
  });
}
