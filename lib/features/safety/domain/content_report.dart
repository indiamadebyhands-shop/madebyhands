/// What a person can report.
enum ReportKind {
  review('Review'),
  product('Product'),
  creator('Creator');

  final String label;
  const ReportKind(this.label);
}

/// Reasons offered when reporting. `firestore.rules` only limits the length,
/// so this list can change freely.
const reportReasons = [
  'Offensive, abusive or hateful',
  'Sexual or inappropriate',
  'Fake, copied or illegal item',
  'Spam or misleading',
  'Shares private information',
  'Something else',
];

/// The review, product or creator being reported.
class ReportTarget {
  final ReportKind kind;

  /// Product the report is about; empty when reporting a creator.
  final String productId;

  /// The creator, or the person who wrote the review.
  final String reportedUserId;

  /// Name shown to the admin, e.g. the product or studio name.
  final String title;

  /// The text of a reported review.
  final String excerpt;

  const ReportTarget({
    required this.kind,
    required this.reportedUserId,
    required this.title,
    this.productId = '',
    this.excerpt = '',
  });
}

class ContentReport {
  final String id;
  final ReportTarget target;
  final String reason;
  final String details;
  final String reporterName;
  final bool isOpen;
  final DateTime? createdAt;

  const ContentReport({
    required this.id,
    required this.target,
    required this.reason,
    this.details = '',
    this.reporterName = '',
    this.isOpen = true,
    this.createdAt,
  });
}

class BlockedPerson {
  final String uid;
  final String name;

  const BlockedPerson({required this.uid, required this.name});
}
