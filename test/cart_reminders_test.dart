import 'package:flutter_test/flutter_test.dart';
import 'package:madebyhands/features/admin/domain/entities/cart_stats.dart';
import 'package:madebyhands/features/buyer/data/cart_snapshot_sync.dart';

class _MemoryStore implements CartSnapshotStore {
  Map<String, dynamic>? saved;
  final writes = <Map<String, dynamic>>[];
  int deletes = 0;
  int reads = 0;

  @override
  Future<Map<String, dynamic>?> read(String userId) async {
    reads += 1;
    return saved;
  }

  @override
  Future<void> write(String userId, Map<String, dynamic> data) async {
    writes.add(data);
    saved = {...?saved, ...data};
  }

  @override
  Future<void> delete(String userId) async {
    deletes += 1;
    saved = null;
  }
}

void main() {
  late _MemoryStore store;
  late DateTime clock;
  late CartSnapshotSync sync;

  setUp(() {
    store = _MemoryStore();
    clock = DateTime(2026, 12, 20, 10);
    sync = CartSnapshotSync(store, now: () => clock);
  });

  Future<void> save(Map<String, int> cart, [String name = 'Clay Moon']) =>
      sync.sync(userId: 'u1', quantities: cart, firstItemName: name);

  group('cart summary', () {
    test('a new cart is saved with counts and no prices', () async {
      await save({'a': 2, 'b': 1});
      expect(store.writes, hasLength(1));
      final data = store.writes.single;
      expect(data['buyerId'], 'u1');
      expect(data['itemCount'], 2);
      expect(data['units'], 3);
      expect(data['firstItemName'], 'Clay Moon');
      expect(data.containsKey('updatedAt'), isTrue);
      expect(data.keys.toSet(), {
        'buyerId',
        'itemCount',
        'units',
        'firstItemName',
        'lastSeenAt',
        'updatedAt',
      });
    });

    test('an unchanged cart is not rewritten until it is a while later', () async {
      await save({'a': 1});
      await save({'a': 1});
      expect(store.writes, hasLength(1));
      clock = clock.add(CartSnapshotSync.touchEvery);
      await save({'a': 1});
      expect(store.writes, hasLength(2));
      // A touch records activity but not a change to the cart.
      expect(store.writes.last.containsKey('updatedAt'), isFalse);
    });

    test('changing the cart marks it as changed', () async {
      await save({'a': 1});
      await save({'a': 3});
      expect(store.writes, hasLength(2));
      expect(store.writes.last['units'], 3);
      expect(store.writes.last.containsKey('updatedAt'), isTrue);
    });

    test('an emptied cart is removed so no reminder follows an order', () async {
      await save({'a': 1});
      await save({});
      expect(store.deletes, 1);
      expect(store.saved, isNull);
      await save({});
      expect(store.deletes, 1);
    });

    test('reopening the app on an unchanged cart is not a change', () async {
      store.saved = {
        'itemCount': 1,
        'units': 2,
        'firstItemName': 'Clay Moon',
      };
      // Products are not loaded yet, so the name is unknown.
      await save({'a': 2}, '');
      expect(store.reads, 1);
      expect(store.writes.single.containsKey('updatedAt'), isFalse);
      expect(store.writes.single['firstItemName'], 'Clay Moon');
    });

    test('a failing store never throws', () async {
      final failing = CartSnapshotSync(_ThrowingStore());
      await failing.sync(
        userId: 'u1',
        quantities: {'a': 1},
        firstItemName: 'x',
      );
    });

    test('reset forgets the previous person', () async {
      await save({'a': 1});
      sync.reset();
      await save({'a': 1});
      expect(store.reads, 2);
    });
  });

  group('abandoned cart counts', () {
    final now = DateTime(2026, 12, 20, 12);
    Map<String, dynamic> cart(Duration idle, {int items = 1, bool reminded = false}) => {
      'itemCount': items,
      'lastSeenAt': now.subtract(idle),
      'updatedAt': now.subtract(idle),
      if (reminded) 'reminderSentAt': now,
    };

    test('splits carts into active, forgotten and stale', () {
      final stats = CartStats.from([
        cart(const Duration(hours: 2)),
        cart(const Duration(hours: 30), items: 3, reminded: true),
        cart(const Duration(days: 3), items: 2),
        cart(const Duration(days: 20)),
        {'itemCount': 0, 'lastSeenAt': now},
      ], now: now);
      expect(stats.withItems, 4);
      expect(stats.activeToday, 1);
      expect(stats.forgotten, 2);
      expect(stats.forgottenItems, 5);
      expect(stats.reminded, 1);
      expect(stats.stale, 1);
    });

    test('lists the forgotten carts with their owners, newest first', () {
      Map<String, dynamic> owned(String id, Duration idle, {int items = 1}) => {
        ...cart(idle, items: items),
        'buyerId': id,
        'units': items,
        'firstItemName': 'Item of $id',
      };
      final stats = CartStats.from([
        owned('older', const Duration(days: 4)),
        owned('newer', const Duration(hours: 30), items: 2),
        owned('active', const Duration(hours: 1)),
        {...cart(const Duration(days: 2))}, // no owner recorded: counted, not listed
      ], now: now);
      expect(stats.forgotten, 3);
      expect(stats.forgottenCarts.map((c) => c.buyerId), ['newer', 'older']);
      expect(stats.forgottenCarts.first.itemCount, 2);
      expect(stats.forgottenCarts.first.firstItemName, 'Item of newer');
    });

    test('the list is capped', () {
      final many = [
        for (var i = 0; i < 30; i++)
          {...cart(Duration(hours: 25 + i)), 'buyerId': 'u$i'},
      ];
      final stats = CartStats.from(many, now: now);
      expect(stats.forgotten, 30);
      expect(stats.forgottenCarts, hasLength(CartStats.listLimit));
    });

    test('no carts gives zeros', () {
      final stats = CartStats.from(const [], now: now);
      expect(stats.withItems, 0);
      expect(stats.forgotten, 0);
    });
  });
}

class _ThrowingStore implements CartSnapshotStore {
  @override
  Future<Map<String, dynamic>?> read(String userId) async =>
      throw Exception('offline');

  @override
  Future<void> write(String userId, Map<String, dynamic> data) async =>
      throw Exception('offline');

  @override
  Future<void> delete(String userId) async => throw Exception('offline');
}
