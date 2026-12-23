import 'package:madebyhands/features/safety/domain/content_report.dart';

/// Reporting content to the admin team and blocking people. Reports and
/// blocks are always made by whoever is signed in.
abstract interface class SafetyRepository {
  Future<void> submitReport({
    required ReportTarget target,
    required String reason,
    String details = '',
  });

  /// People [userId] has blocked. Their products, storefront and reviews are
  /// hidden from that person only.
  Stream<List<BlockedPerson>> watchBlocked(String userId);
  Future<void> block(BlockedPerson person);
  Future<void> unblock(String uid);

  /// Admin only: newest first.
  Stream<List<ContentReport>> watchReports();
  Future<void> resolveReport(String reportId);

  /// Admin only: deletes a reported review and closes the report.
  Future<void> removeReview(ContentReport report);
}
