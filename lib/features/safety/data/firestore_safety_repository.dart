import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:madebyhands/core/services/notification_messaging_service.dart';
import 'package:madebyhands/features/auth/domain/entities/user_entity.dart';
import 'package:madebyhands/features/safety/domain/content_report.dart';
import 'package:madebyhands/features/safety/domain/safety_repository.dart';

/// Reports live in `reports`, blocks in `users/{uid}/blocked/{blockedUid}`.
class FirestoreSafetyRepository implements SafetyRepository {
  final FirebaseFirestore firestore;

  /// Who is signed in right now; read at the moment of each action.
  final UserEntity? Function() currentUser;

  FirestoreSafetyRepository({
    required this.firestore,
    required this.currentUser,
  });

  CollectionReference<Map<String, dynamic>> get _reports =>
      firestore.collection('reports');

  CollectionReference<Map<String, dynamic>> _blocked(String uid) =>
      firestore.collection('users').doc(uid).collection('blocked');

  UserEntity get _user =>
      currentUser() ?? (throw StateError('Please sign in again.'));

  /// Keeps text inside the lengths `firestore.rules` allows.
  static String _clip(String text, int length) {
    final trimmed = text.trim();
    return trimmed.length <= length ? trimmed : trimmed.substring(0, length);
  }

  @override
  Future<void> submitReport({
    required ReportTarget target,
    required String reason,
    String details = '',
  }) async {
    final user = _user;
    final title = _clip(target.title, 200);
    final message = '${target.kind.label} reported: "$title". $reason.';
    final report = _reports.doc();
    final batch = firestore.batch()
      ..set(report, {
        'kind': target.kind.name,
        'productId': target.productId,
        'reportedUserId': target.reportedUserId,
        'title': title,
        'excerpt': _clip(target.excerpt, 1000),
        'reason': reason,
        'details': _clip(details, 500),
        'reporterId': user.uid,
        'reporterName': _clip(user.name, 100),
        'status': 'open',
        'createdAt': FieldValue.serverTimestamp(),
      })
      ..set(firestore.collection('notifications').doc(), {
        'type': 'admin',
        'category': 'content_report',
        'title': 'New report',
        'message': message,
        'targetId': report.id,
        'createdAt': FieldValue.serverTimestamp(),
        'isRead': false,
      });
    await batch.commit();
    NotificationMessagingService.sendPushNotification(
      targetUserId: 'admin',
      title: 'New report',
      message: message,
      category: 'content_report',
      targetId: report.id,
    );
  }

  @override
  Stream<List<BlockedPerson>> watchBlocked(String userId) =>
      _blocked(userId).snapshots().map(
        (snapshot) => [
          for (final doc in snapshot.docs)
            BlockedPerson(
              uid: doc.id,
              name: doc.data()['name'] as String? ?? '',
            ),
        ],
      );

  @override
  Future<void> block(BlockedPerson person) =>
      _blocked(_user.uid).doc(person.uid).set({
        'name': _clip(person.name, 100),
        'createdAt': FieldValue.serverTimestamp(),
      });

  @override
  Future<void> unblock(String uid) => _blocked(_user.uid).doc(uid).delete();

  @override
  Stream<List<ContentReport>> watchReports() => _reports
      .orderBy('createdAt', descending: true)
      .limit(300)
      .snapshots()
      .map((snapshot) => snapshot.docs.map(_fromDocument).toList());

  static ContentReport _fromDocument(
    QueryDocumentSnapshot<Map<String, dynamic>> doc,
  ) {
    final data = doc.data();
    String text(String key) => data[key] as String? ?? '';
    return ContentReport(
      id: doc.id,
      target: ReportTarget(
        kind: ReportKind.values.asNameMap()[text('kind')] ?? ReportKind.product,
        productId: text('productId'),
        reportedUserId: text('reportedUserId'),
        title: text('title'),
        excerpt: text('excerpt'),
      ),
      reason: text('reason'),
      details: text('details'),
      reporterName: text('reporterName'),
      isOpen: text('status') != 'resolved',
      createdAt: (data['createdAt'] as Timestamp?)?.toDate(),
    );
  }

  Map<String, dynamic> get _resolved => {
    'status': 'resolved',
    'resolvedBy': _user.uid,
    'resolvedAt': FieldValue.serverTimestamp(),
  };

  @override
  Future<void> resolveReport(String reportId) =>
      _reports.doc(reportId).update(_resolved);

  @override
  Future<void> removeReview(ContentReport report) {
    final batch = firestore.batch()
      ..delete(
        firestore
            .collection('products')
            .doc(report.target.productId)
            .collection('reviews')
            .doc(report.target.reportedUserId),
      )
      ..update(_reports.doc(report.id), _resolved);
    return batch.commit();
  }
}
