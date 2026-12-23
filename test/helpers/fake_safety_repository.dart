import 'dart:async';

import 'package:madebyhands/features/safety/domain/content_report.dart';
import 'package:madebyhands/features/safety/domain/safety_repository.dart';

/// Keeps reports and blocks in memory.
class FakeSafetyRepository implements SafetyRepository {
  final List<ContentReport> reports;
  final List<BlockedPerson> blocked = [];
  final List<String> removedReviews = [];
  final _changes = StreamController<void>.broadcast();
  Object? failWith;

  FakeSafetyRepository([List<ContentReport> reports = const []])
    : reports = [...reports];

  @override
  Future<void> submitReport({
    required ReportTarget target,
    required String reason,
    String details = '',
  }) async {
    if (failWith != null) throw failWith!;
    reports.add(
      ContentReport(
        id: 'r${reports.length + 1}',
        target: target,
        reason: reason,
        details: details,
      ),
    );
  }

  @override
  Stream<List<BlockedPerson>> watchBlocked(String userId) async* {
    yield [...blocked];
    yield* _changes.stream.map((_) => [...blocked]);
  }

  @override
  Future<void> block(BlockedPerson person) async {
    blocked.add(person);
    _changes.add(null);
  }

  @override
  Future<void> unblock(String uid) async {
    blocked.removeWhere((person) => person.uid == uid);
    _changes.add(null);
  }

  @override
  Stream<List<ContentReport>> watchReports() async* {
    yield [...reports];
    yield* _changes.stream.map((_) => [...reports]);
  }

  @override
  Future<void> resolveReport(String reportId) async {
    final index = reports.indexWhere((report) => report.id == reportId);
    final old = reports[index];
    reports[index] = ContentReport(
      id: old.id,
      target: old.target,
      reason: old.reason,
      isOpen: false,
    );
    _changes.add(null);
  }

  @override
  Future<void> removeReview(ContentReport report) async {
    removedReviews.add(
      '${report.target.productId}/${report.target.reportedUserId}',
    );
    await resolveReport(report.id);
  }
}
