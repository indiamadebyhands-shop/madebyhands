// The platform interfaces come with the Firebase packages the app uses.
// ignore_for_file: depend_on_referenced_packages
import 'package:cloud_firestore_platform_interface/cloud_firestore_platform_interface.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_core_platform_interface/test.dart';

/// Answers `FirebaseFirestore.instance` from [data], a map of collection path
/// → document id → fields, so screens that read Firestore directly can be
/// built in widget tests. Filters and ordering are ignored; writes do nothing.
Future<void> installFakeFirestore(
  Map<String, Map<String, Map<String, dynamic>>> data,
) async {
  setupFirebaseCoreMocks();
  if (Firebase.apps.isEmpty) await Firebase.initializeApp();
  FirebaseFirestorePlatform.instance = _FakeFirestore(data);
}

class _FakeFirestore extends FirebaseFirestorePlatform {
  final Map<String, Map<String, Map<String, dynamic>>> data;

  _FakeFirestore(this.data);

  @override
  FirebaseFirestorePlatform delegateFor({
    required FirebaseApp app,
    required String databaseId,
  }) => this;

  @override
  CollectionReferencePlatform collection(String collectionPath) =>
      _FakeCollection(this, collectionPath);

  @override
  DocumentReferencePlatform doc(String documentPath) =>
      _FakeDocument(this, documentPath);

  DocumentSnapshotPlatform snapshot(String path) {
    final cut = path.lastIndexOf('/');
    return DocumentSnapshotPlatform(
      this,
      path,
      data[path.substring(0, cut)]?[path.substring(cut + 1)],
      PigeonSnapshotMetadata(hasPendingWrites: false, isFromCache: false),
    );
  }
}

class _FakeCollection extends CollectionReferencePlatform {
  final _FakeFirestore _store;

  _FakeCollection(this._store, String path) : super(_store, path);

  @override
  Map<String, dynamic> get parameters => const {
    'where': <List<dynamic>>[],
    'orderBy': <List<dynamic>>[],
  };

  QuerySnapshotPlatform get _result => QuerySnapshotPlatform(
    [
      for (final id in _store.data[path]?.keys ?? const <String>[])
        _store.snapshot('$path/$id'),
    ],
    const [],
    SnapshotMetadataPlatform(false, false),
  );

  @override
  DocumentReferencePlatform doc([String? path]) =>
      _FakeDocument(_store, '${this.path}/${path ?? 'new'}');

  @override
  Future<QuerySnapshotPlatform> get([
    GetOptions options = const GetOptions(),
  ]) async => _result;

  @override
  Stream<QuerySnapshotPlatform> snapshots({
    bool includeMetadataChanges = false,
    required ListenSource listenSource,
  }) => Stream.value(_result);

  @override
  QueryPlatform where(List<List<dynamic>> conditions) => this;

  @override
  QueryPlatform orderBy(Iterable<List<dynamic>> orders) => this;

  @override
  QueryPlatform limit(int limit) => this;
}

class _FakeDocument extends DocumentReferencePlatform {
  final _FakeFirestore _store;

  _FakeDocument(this._store, String path) : super(_store, path);

  @override
  CollectionReferencePlatform collection(String collectionPath) =>
      _FakeCollection(_store, '$path/$collectionPath');

  @override
  Future<DocumentSnapshotPlatform> get([
    GetOptions options = const GetOptions(),
  ]) async => _store.snapshot(path);

  @override
  Stream<DocumentSnapshotPlatform> snapshots({
    bool includeMetadataChanges = false,
    required ListenSource listenSource,
  }) => Stream.value(_store.snapshot(path));

  @override
  Future<void> set(Map<String, dynamic> data, [SetOptions? options]) async {}

  @override
  Future<void> update(Map<FieldPath, dynamic> data) async {}
}
