import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';

/// Where the small online copy of a buyer's cart lives (`cart_snapshots/{uid}`).
abstract interface class CartSnapshotStore {
  Future<Map<String, dynamic>?> read(String userId);
  Future<void> write(String userId, Map<String, dynamic> data);
  Future<void> delete(String userId);
}

class FirestoreCartSnapshotStore implements CartSnapshotStore {
  final FirebaseFirestore firestore;

  FirestoreCartSnapshotStore(this.firestore);

  DocumentReference<Map<String, dynamic>> _doc(String userId) =>
      firestore.collection('cart_snapshots').doc(userId);

  @override
  Future<Map<String, dynamic>?> read(String userId) async =>
      (await _doc(userId).get()).data();

  @override
  Future<void> write(String userId, Map<String, dynamic> data) =>
      _doc(userId).set({
        for (final entry in data.entries)
          entry.key: identical(entry.value, cartSnapshotServerTime)
              ? FieldValue.serverTimestamp()
              : entry.value,
      }, SetOptions(merge: true));

  @override
  Future<void> delete(String userId) => _doc(userId).delete();
}

/// Marks a time that the store should fill in with the server's clock.
const Object cartSnapshotServerTime = Object();

/// Keeps a tiny online summary of the cart (how many items, the first item's
/// name, when it last changed) so the server can send a "your cart is
/// waiting" reminder and the admin panel can count abandoned carts. The cart
/// itself stays on the device; no prices, addresses or contact details are
/// stored here. Everything is best-effort and never blocks the app.
class CartSnapshotSync {
  /// An unchanged cart is touched at most this often, so reading the cart does
  /// not turn into a write every time.
  static const touchEvery = Duration(minutes: 30);

  final CartSnapshotStore _store;
  final DateTime Function() _now;

  /// What is saved online, once known this session. `_known` is false until
  /// the first sync; `_savedCount == 0` means nothing is saved.
  bool _known = false;
  int _savedCount = 0;
  int _savedUnits = 0;
  String _savedName = '';
  DateTime? _lastWrite;

  CartSnapshotSync(this._store, {DateTime Function()? now})
    : _now = now ?? DateTime.now;

  /// Forgets what was written, e.g. when another person signs in.
  void reset() {
    _known = false;
    _savedCount = 0;
    _savedUnits = 0;
    _savedName = '';
    _lastWrite = null;
  }

  /// Records the cart as it is now. An empty cart removes the summary, so a
  /// finished order is never followed by a reminder. [firstItemName] may be
  /// empty while the product list is still loading; the saved name is kept.
  Future<void> sync({
    required String userId,
    required Map<String, int> quantities,
    required String firstItemName,
  }) async {
    try {
      final items = quantities.values.where((quantity) => quantity > 0);
      if (items.isEmpty) {
        if (_known && _savedCount == 0) return;
        await _store.delete(userId);
        _known = true;
        _savedCount = 0;
        _savedUnits = 0;
        _savedName = '';
        return;
      }
      if (!_known) {
        // First time this session: find out what is already saved.
        final saved = await _store.read(userId);
        _savedCount = (saved?['itemCount'] as num?)?.toInt() ?? 0;
        _savedUnits = (saved?['units'] as num?)?.toInt() ?? 0;
        _savedName = saved?['firstItemName'] as String? ?? '';
        _known = true;
      }
      final count = items.length;
      final units = items.fold<int>(0, (total, quantity) => total + quantity);
      var name = firstItemName.trim();
      if (name.length > 80) name = name.substring(0, 80);
      final nameChanged = name.isNotEmpty && name != _savedName;
      final changed = count != _savedCount || units != _savedUnits || nameChanged;
      final last = _lastWrite;
      if (!changed && last != null && _now().difference(last) < touchEvery) {
        return;
      }
      final keptName = name.isNotEmpty ? name : _savedName;
      await _store.write(userId, {
        'buyerId': userId,
        'itemCount': count,
        'units': units,
        'firstItemName': keptName,
        'lastSeenAt': cartSnapshotServerTime,
        if (changed) 'updatedAt': cartSnapshotServerTime,
      });
      _savedCount = count;
      _savedUnits = units;
      _savedName = keptName;
      _lastWrite = _now();
    } catch (error) {
      debugPrint('Cart summary not saved: $error');
    }
  }
}
