import 'package:madebyhands/features/buyer/domain/entities/product.dart';
import 'package:madebyhands/features/orders/domain/order_status.dart';

enum BuyerProductNotificationReason { wishlisted, purchased, both }

enum BuyerNotificationType { newProduct, order, support, announcement }

class BuyerProductNotification {
  final String id;
  final Product? product;
  final String category;
  final DateTime publishedAt;
  final BuyerProductNotificationReason? reason;
  final BuyerNotificationType type;
  final String? orderId;
  final String? orderStatus;
  final String? orderRejectionReason;
  final String? customTitle;
  final String? customMessage;
  final String? ticketId;

  const BuyerProductNotification({
    required this.id,
    required this.product,
    required this.category,
    required this.publishedAt,
    required this.reason,
    this.type = BuyerNotificationType.newProduct,
    this.orderId,
    this.orderStatus,
    this.orderRejectionReason,
    this.customTitle,
    this.customMessage,
    this.ticketId,
  });

  const BuyerProductNotification.order({
    required this.id,
    required this.orderId,
    required this.orderStatus,
    required this.publishedAt,
    this.orderRejectionReason,
  })  : product = null,
        category = '',
        reason = null,
        type = BuyerNotificationType.order,
        customTitle = null,
        customMessage = null,
        ticketId = null;

  const BuyerProductNotification.support({
    required this.id,
    required String title,
    required String message,
    required this.publishedAt,
    this.ticketId,
  })  : product = null,
        category = '',
        reason = null,
        type = BuyerNotificationType.support,
        orderId = null,
        orderStatus = null,
        orderRejectionReason = null,
        customTitle = title,
        customMessage = message;

  /// A message the admins sent to everyone.
  const BuyerProductNotification.announcement({
    required this.id,
    required String title,
    required String message,
    required this.publishedAt,
  })  : product = null,
        category = '',
        reason = null,
        type = BuyerNotificationType.announcement,
        orderId = null,
        orderStatus = null,
        orderRejectionReason = null,
        ticketId = null,
        customTitle = title,
        customMessage = message;

  String get title {
    if (type == BuyerNotificationType.support ||
        type == BuyerNotificationType.announcement) {
      return customTitle ?? 'Support Update';
    }
    if (type != BuyerNotificationType.order) return 'New in $category';
    final bucket = OrderStatus.buyerStatus(orderStatus ?? '');
    return switch (bucket) {
      OrderStatus.rejected || OrderStatus.cancelled => 'Order rejected',
      OrderStatus.delivered => 'Order delivered',
      OrderStatus.dispatched => 'Order dispatched',
      OrderStatus.placed => 'Order placed',
      _ => 'Order accepted',
    };
  }

  String get message {
    if (type == BuyerNotificationType.support ||
        type == BuyerNotificationType.announcement) {
      return customMessage ?? '';
    }
    if (type != BuyerNotificationType.order) {
      return switch (reason) {
        BuyerProductNotificationReason.wishlisted =>
          '${product!.artisan} added ${product!.name} in a category you have wishlisted.',
        BuyerProductNotificationReason.purchased =>
          '${product!.artisan} added ${product!.name} in a category you have purchased from.',
        BuyerProductNotificationReason.both =>
          '${product!.artisan} added ${product!.name} in a category you follow.',
        null => '',
      };
    }

    final bucket = OrderStatus.buyerStatus(orderStatus ?? '');
    if (bucket == OrderStatus.rejected || bucket == OrderStatus.cancelled) {
      final reason = (orderRejectionReason ?? '').trim();
      final reasonText = reason.isEmpty ? '' : ' Reason: $reason.';
      return 'Order #$orderId was rejected.$reasonText '
          'You will be refunded in full, and the money reaches your account '
          'within 5 to 7 working days.';
    }
    if (bucket == OrderStatus.delivered) {
      return 'Order #$orderId has been delivered.';
    }
    if (bucket == OrderStatus.dispatched) {
      return 'Order #$orderId has been dispatched. Track it with the details provided.';
    }
    if (bucket == OrderStatus.placed) {
      return 'Order #$orderId is with the creator. We will tell you when it is accepted.';
    }
    return 'Order #$orderId has been accepted by the creator and is now being prepared.';
  }
}
