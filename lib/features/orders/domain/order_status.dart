/// Order status helpers.
///
/// Status strings are mixed-case in Firestore: the API writes 'Placed', older
/// records use 'Accepted', 'pending' or 'Completed'. Always compare through
/// [normalize] instead of raw string equality.
abstract final class OrderStatus {
  /// Up to this many photos of the packed item are required at dispatch.
  static const maxDispatchPhotos = 4;

  static const placed = 'placed';
  static const confirmed = 'confirmed';
  static const processing = 'processing';
  static const inTransit = 'in_transit';
  static const shipped = 'shipped';
  static const outForDelivery = 'out_for_delivery';
  static const delivered = 'delivered';
  static const rejected = 'rejected';
  static const cancelled = 'cancelled';

  /// Buyer-facing bucket only — never a real stored order status. Covers
  /// every granular creator step from `inTransit` onward, once a carrier and
  /// consignment number exist.
  static const dispatched = 'dispatched';

  static const shipmentFlow = <String>[
    placed,
    confirmed,
    processing,
    inTransit,
    shipped,
    outForDelivery,
    delivered,
  ];

  /// The exact strings creators write to Firestore. `firestore.rules` only
  /// accepts these values from a creator.
  static const _storedValues = <String, String>{
    placed: 'Placed',
    confirmed: 'Confirmed',
    processing: 'Processing',
    inTransit: 'In-Transit',
    shipped: 'Shipped',
    outForDelivery: 'Out for Delivery',
    delivered: 'Delivered',
    rejected: 'Rejected',
    cancelled: 'Cancelled',
  };

  static String normalize(String value) {
    final normalized = value
        .trim()
        .toLowerCase()
        .replaceAll('-', '_')
        .replaceAll(RegExp(r'\s+'), '_');
    return switch (normalized) {
      'pending' => placed,
      'accepted' => confirmed,
      'completed' => delivered,
      'intransit' => inTransit,
      _ => normalized,
    };
  }

  static String label(String value) => switch (normalize(value)) {
    placed => 'Order placed',
    confirmed => 'Order confirmed',
    processing => 'Processing',
    inTransit => 'In transit',
    shipped => 'Shipped',
    outForDelivery => 'Out for delivery',
    delivered => 'Delivered',
    rejected => 'Rejected',
    cancelled => 'Cancelled',
    dispatched => 'Dispatched',
    _ => value.trim().isEmpty ? 'Status unavailable' : value,
  };

  /// Short label for badges, e.g. 'In transit'.
  static String shortLabel(String value) => switch (normalize(value)) {
    placed => 'New',
    confirmed => 'Confirmed',
    _ => label(value),
  };

  /// The Firestore value for a normalized status.
  static String storedValue(String status) =>
      _storedValues[normalize(status)] ?? status;

  static int shipmentStep(String value) =>
      shipmentFlow.indexOf(normalize(value));

  /// The next fulfilment step a creator can set, or null when the order is
  /// finished. 'Out for delivery' is no longer offered: after 'Shipped' the
  /// creator goes straight to 'Delivered'. Older orders that already hold
  /// that status still show it and can be moved on to 'Delivered'.
  static String? next(String value) {
    final step = shipmentStep(value);
    if (step < 0 || step >= shipmentFlow.length - 1) return null;
    final upcoming = shipmentFlow[step + 1];
    return upcoming == outForDelivery ? delivered : upcoming;
  }

  static bool isRejectedOrCancelled(String value) {
    final status = normalize(value);
    return status == rejected || status == cancelled;
  }

  static bool isNew(String value) => normalize(value) == placed;

  /// Still being handled: placed and waiting for the creator, or accepted and
  /// not yet delivered. Such orders block deleting or deactivating an account
  /// and deleting a product that is in them.
  static bool isActive(String value) => isNew(value) || isInProgress(value);

  static bool isDelivered(String value) => normalize(value) == delivered;

  /// Accepted by the creator and not yet delivered.
  static bool isInProgress(String value) {
    final step = shipmentStep(value);
    return step > 0 && step < shipmentFlow.length - 1;
  }

  /// Before dispatch, i.e. still rejectable with a refund.
  static bool canReject(String value) {
    final status = normalize(value);
    return status == placed || status == confirmed || status == processing;
  }

  /// Buyer-facing status bucket. Creators and admins still track the full
  /// granular pipeline (placed → confirmed → processing → in_transit →
  /// shipped → out_for_delivery → delivered) to manage fulfilment, but
  /// buyers see a simpler 4-step journey: "Placed" → "Confirmed" (accepted,
  /// tracking not yet available) → "Dispatched" (carrier handed off, track
  /// with the provided details) → "Delivered". Rejected and cancelled
  /// orders stay their own distinct, clearly-flagged state.
  static String buyerStatus(String value) {
    final normalized = normalize(value);
    if (normalized == delivered) return delivered;
    if (isRejectedOrCancelled(normalized)) return normalized;
    if (normalized == placed) return placed;
    final step = shipmentStep(normalized);
    if (step >= shipmentFlow.indexOf(inTransit)) return dispatched;
    return confirmed;
  }

  /// The label a buyer sees for [value] — see [buyerStatus].
  static String buyerLabel(String value) => label(buyerStatus(value));

  /// Phone-notification wording for the buyer when a creator moves an order
  /// to [value], or null for internal steps the buyer doesn't track
  /// (processing, shipped), so they aren't notified about every small step.
  static ({String title, String message})? buyerPush(String value) =>
      switch (normalize(value)) {
        confirmed => (
          title: 'Order confirmed',
          message: 'The creator has accepted your order and is preparing it.',
        ),
        inTransit => (
          title: 'Order dispatched',
          message: 'Your order is on its way. Tap to track it.',
        ),
        outForDelivery => (
          title: 'Out for delivery',
          message: 'Your order will reach you soon.',
        ),
        delivered => (
          title: 'Order delivered',
          message: 'Your order has been delivered. Tell others what you think!',
        ),
        _ => null,
      };
}
