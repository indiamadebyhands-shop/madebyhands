/// Abandoned-cart numbers for the admin Overview, built from the small
/// `cart_snapshots/{buyerId}` summaries the buyer app keeps (item count, when
/// the cart last changed, when it was last seen, whether a reminder went out).
/// One forgotten cart, for the admin's "who left a cart" list.
class ForgottenCart {
  final String buyerId;
  final int itemCount;
  final int units;
  final String firstItemName;
  final Duration idle;
  final bool reminded;

  const ForgottenCart({
    required this.buyerId,
    required this.itemCount,
    required this.units,
    required this.firstItemName,
    required this.idle,
    required this.reminded,
  });
}

class CartStats {
  /// The list shows at most this many carts, most recently used first.
  static const listLimit = 20;

  /// A cart nobody has touched for this long counts as forgotten.
  static const forgottenAfter = Duration(hours: 24);

  /// Carts idle longer than this are no longer counted as "waiting": the
  /// reminder window has passed.
  static const waitingWindow = Duration(days: 7);

  /// Carts with something in them, in total.
  final int withItems;

  /// Carts used within the last day (the person is probably still deciding).
  final int activeToday;

  /// Carts idle for a day or more, but not older than a week.
  final int forgotten;

  /// Items sitting in those forgotten carts.
  final int forgottenItems;

  /// Forgotten carts that already got a reminder push.
  final int reminded;

  /// Carts idle for more than a week.
  final int stale;

  /// The forgotten carts themselves (up to [listLimit]), most recent first.
  final List<ForgottenCart> forgottenCarts;

  const CartStats({
    this.withItems = 0,
    this.activeToday = 0,
    this.forgotten = 0,
    this.forgottenItems = 0,
    this.reminded = 0,
    this.stale = 0,
    this.forgottenCarts = const [],
  });

  /// [summaries] are the document data maps; times may be `DateTime`s or
  /// Firestore `Timestamp`s (anything with `toDate()`).
  factory CartStats.from(
    Iterable<Map<String, dynamic>> summaries, {
    required DateTime now,
  }) {
    DateTime? time(Object? value) {
      if (value == null) return null;
      if (value is DateTime) return value;
      try {
        final converted = (value as dynamic).toDate();
        return converted is DateTime ? converted : null;
      } catch (_) {
        return null;
      }
    }

    var withItems = 0, activeToday = 0, forgotten = 0;
    var forgottenItems = 0, reminded = 0, stale = 0;
    final list = <ForgottenCart>[];
    for (final data in summaries) {
      final items = (data['itemCount'] as num?)?.toInt() ?? 0;
      if (items <= 0) continue;
      withItems += 1;
      final seen = time(data['lastSeenAt']) ?? time(data['updatedAt']);
      if (seen == null) continue;
      final idle = now.difference(seen);
      if (idle < forgottenAfter) {
        activeToday += 1;
      } else if (idle <= waitingWindow) {
        forgotten += 1;
        forgottenItems += items;
        final wasReminded = data['reminderSentAt'] != null;
        if (wasReminded) reminded += 1;
        final buyerId = data['buyerId'];
        if (buyerId is String && buyerId.isNotEmpty) {
          list.add(
            ForgottenCart(
              buyerId: buyerId,
              itemCount: items,
              units: (data['units'] as num?)?.toInt() ?? items,
              firstItemName: data['firstItemName'] as String? ?? '',
              idle: idle,
              reminded: wasReminded,
            ),
          );
        }
      } else {
        stale += 1;
      }
    }
    return CartStats(
      withItems: withItems,
      activeToday: activeToday,
      forgotten: forgotten,
      forgottenItems: forgottenItems,
      reminded: reminded,
      stale: stale,
      forgottenCarts: (list..sort((a, b) => a.idle.compareTo(b.idle)))
          .take(listLimit)
          .toList(growable: false),
    );
  }
}
