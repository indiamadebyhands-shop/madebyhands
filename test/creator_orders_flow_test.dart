import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:madebyhands/core/error/failures.dart';
import 'package:madebyhands/core/theme/app_theme.dart';
import 'package:madebyhands/core/widgets/system_bar_padding.dart';
import 'package:madebyhands/features/buyer/domain/entities/buyer_order.dart';
import 'package:madebyhands/features/creator/domain/entities/creator_order.dart';
import 'package:madebyhands/features/creator/domain/entities/creator_profile.dart';
import 'package:madebyhands/features/creator/domain/repositories/creator_repository.dart';
import 'package:madebyhands/features/creator/presentation/bloc/creator_bloc.dart';
import 'package:madebyhands/features/creator/presentation/views/creator_orders_view.dart';
import 'package:madebyhands/init_dependencies.dart';

class _FakeCreatorRepository implements CreatorRepository {
  final List<CreatorOrder> orders;
  final updates = <({String orderId, String status, int photos})>[];

  _FakeCreatorRepository(this.orders);

  @override
  Stream<List<CreatorOrder>> watchCreatorOrders(String uid) =>
      Stream.value(orders);

  @override
  Future<Either<Failure, void>> updateOrderStatus(
    String orderId,
    String status, {
    String? consignmentNumber,
    String? carrierName,
    List<Uint8List> dispatchPhotos = const [],
  }) async {
    updates.add((
      orderId: orderId,
      status: status,
      photos: dispatchPhotos.length,
    ));
    return right(null);
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

CreatorOrder _order(String status) => CreatorOrder(
  id: 'order-abc123',
  buyerId: 'b1',
  buyerName: 'Suhani',
  createdAt: DateTime(2026, 10, 1),
  status: status,
  totalAmount: 1299,
  items: const [
    BuyerOrderItem(
      productId: 'p1',
      name: 'Clay Vase',
      quantity: 1,
      unitPrice: 1299,
    ),
  ],
  deliveryAddress: '42 MG Road, Indore',
);

final _profile = CreatorProfile(
  uid: 'c1',
  name: 'Asha',
  profileImage: '',
  bio: '',
  location: '',
  socialLinks: const [],
  portfolio: const [],
  story: '',
  verificationStatus: 'Verified',
);

void main() {
  late _FakeCreatorRepository repository;

  Future<void> openOrder(
    WidgetTester tester,
    String status, {
    String tab = 'Active',
    double navigationBarHeight = 0,
  }) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    tester.view.padding = FakeViewPadding(bottom: navigationBarHeight);
    tester.view.viewPadding = FakeViewPadding(bottom: navigationBarHeight);
    addTearDown(tester.view.reset);
    repository = _FakeCreatorRepository([_order(status)]);
    serviceLocator.registerSingleton<CreatorRepository>(repository);
    addTearDown(serviceLocator.reset);

    // Provided above MaterialApp, as in main.dart, so the bottom sheet and
    // dialogs (which live in the Navigator's overlay) can reach the bloc.
    await tester.pumpWidget(
      BlocProvider(
        create: (_) => CreatorBloc(creatorRepository: repository),
        child: MaterialApp(
          theme: AppTheme.lightThemeMode,
          builder: (_, child) => SystemBarPadding(child: child!),
          home: Scaffold(body: CreatorOrdersView(profile: _profile)),
        ),
      ),
    );
    await tester.pumpAndSettle();
    // Shipped orders sit under the "Active" tab.
    await tester.tap(find.textContaining('$tab ('));
    await tester.pumpAndSettle();
    await tester.tap(find.textContaining('Suhani').first);
    await tester.pumpAndSettle();
  }

  testWidgets('creator order invoice buttons clear Android navigation', (
    tester,
  ) async {
    const navigationBarHeight = 48.0;
    const navigationBarTop = 844.0 - navigationBarHeight;
    await openOrder(tester, 'shipped', navigationBarHeight: navigationBarHeight);

    final sheet = find.byType(BottomSheet);
    expect(tester.getRect(sheet).bottom, navigationBarTop);
    await tester.scrollUntilVisible(
      find.text('Buyer Invoice'),
      160,
      scrollable: find.descendant(
        of: sheet,
        matching: find.byType(Scrollable),
      ),
    );
    await tester.pumpAndSettle();
    for (final label in ['Buyer Invoice', 'Seller Invoice']) {
      final button = find.ancestor(
        of: find.text(label),
        matching: find.byWidgetPredicate((widget) => widget is OutlinedButton),
      );
      expect(button.hitTestable(), findsOneWidget);
      expect(tester.getRect(button).bottom, lessThanOrEqualTo(navigationBarTop));
    }
  });

  testWidgets('marking an order delivered asks for confirmation first', (
    tester,
  ) async {
    await openOrder(tester, 'shipped');

    await tester.tap(find.text('Mark as delivered'));
    await tester.pumpAndSettle();

    expect(find.text('Confirm delivery'), findsOneWidget);
    expect(
      find.textContaining('Only mark this order as delivered'),
      findsOneWidget,
    );
    expect(repository.updates, isEmpty);

    // Confirming without ticking the box is refused.
    await tester.tap(find.text('Mark delivered'));
    await tester.pumpAndSettle();
    expect(
      find.text('Please confirm the statement above to continue.'),
      findsOneWidget,
    );
    expect(repository.updates, isEmpty);

    await tester.tap(find.byType(CheckboxListTile));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Mark delivered'));
    await tester.pumpAndSettle();

    expect(repository.updates, hasLength(1));
    expect(repository.updates.single.status, 'Delivered');
    expect(tester.takeException(), isNull);
  });

  testWidgets('cancelling the delivered confirmation changes nothing', (
    tester,
  ) async {
    await openOrder(tester, 'shipped');

    await tester.tap(find.text('Mark as delivered'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();

    expect(repository.updates, isEmpty);
    expect(tester.takeException(), isNull);
  });

  group('dispatching an order', () {
    // A valid 1×1 PNG, so the thumbnail has real image bytes.
    final pixel = Uint8List.fromList(const [
      137,
      80,
      78,
      71,
      13,
      10,
      26,
      10,
      0,
      0,
      0,
      13,
      73,
      72,
      68,
      82,
      0,
      0,
      0,
      1,
      0,
      0,
      0,
      1,
      8,
      6,
      0,
      0,
      0,
      31,
      21,
      196,
      137,
      0,
      0,
      0,
      13,
      73,
      68,
      65,
      84,
      120,
      156,
      99,
      248,
      15,
      4,
      0,
      9,
      251,
      3,
      253,
      227,
      85,
      242,
      156,
      0,
      0,
      0,
      0,
      73,
      69,
      78,
      68,
      174,
      66,
      96,
      130,
    ]);

    setUp(() => pickDispatchPhotos = (_, limit) async => [pixel]);
    tearDown(() => pickDispatchPhotos = null);

    Future<void> fillDispatchDetails(WidgetTester tester) async {
      await tester.tap(find.text('Mark as In-Transit'));
      await tester.pumpAndSettle();
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Tracking ID *'),
        'SP123456789IN',
      );
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Confirm Tracking ID *'),
        'SP123456789IN',
      );
      await tester.tap(find.text('Select Courier Partner'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Blue Dart').last);
      await tester.pumpAndSettle();
    }

    Future<void> confirm(WidgetTester tester) async {
      final button = find.text('Confirm & Move to In-Transit');
      await tester.ensureVisible(button);
      await tester.tap(button);
      await tester.pumpAndSettle();
    }

    testWidgets('needs at least one packed-item photo', (tester) async {
      await openOrder(tester, 'processing');
      await fillDispatchDetails(tester);
      await confirm(tester);

      expect(
        find.text('Add at least one photo of the packed item.'),
        findsOneWidget,
      );
      expect(repository.updates, isEmpty);
      expect(tester.takeException(), isNull);
    });

    testWidgets('sends the photos with the dispatch details', (tester) async {
      await openOrder(tester, 'processing');
      await fillDispatchDetails(tester);
      final takePhoto = find.text('Take photo');
      await tester.ensureVisible(takePhoto);
      await tester.tap(takePhoto);
      await tester.pumpAndSettle();
      expect(find.text('Photos of the packed item * (1/4)'), findsOneWidget);

      await confirm(tester);
      expect(repository.updates, hasLength(1));
      expect(repository.updates.single.status, 'In-Transit');
      expect(repository.updates.single.photos, 1);
      expect(tester.takeException(), isNull);
    });
  });

  group('accepting is final', () {
    testWidgets('a confirmed order cannot be rejected any more', (tester) async {
      await openOrder(tester, 'confirmed');

      expect(find.text('Reject Order'), findsNothing);
      expect(find.text('Mark as Processing'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('accepting asks first and warns it cannot be undone', (
      tester,
    ) async {
      await openOrder(tester, 'placed', tab: 'New');
      // The detail sheet offers both buttons for a new order.
      expect(find.text('Reject Order'), findsOneWidget);

      await tester.tap(find.text('Mark as Confirmed'));
      await tester.pumpAndSettle();
      expect(find.textContaining('you cannot reject it'), findsOneWidget);
      expect(repository.updates, isEmpty);

      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();
      expect(repository.updates, isEmpty);

      await tester.tap(find.text('Mark as Confirmed'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Yes, accept'));
      await tester.pumpAndSettle();
      expect(repository.updates, hasLength(1));
      expect(repository.updates.single.status, 'Confirmed');
      expect(tester.takeException(), isNull);
    });
  });

  testWidgets('search narrows the order lists and can be cleared', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    repository = _FakeCreatorRepository([_order('shipped')]);
    serviceLocator.registerSingleton<CreatorRepository>(repository);
    addTearDown(serviceLocator.reset);
    await tester.pumpWidget(
      BlocProvider(
        create: (_) => CreatorBloc(creatorRepository: repository),
        child: MaterialApp(
          theme: AppTheme.lightThemeMode,
          home: Scaffold(body: CreatorOrdersView(profile: _profile)),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.textContaining('Active (1)'), findsOneWidget);

    await tester.enterText(find.byType(TextField), 'zzz-nothing');
    await tester.pumpAndSettle();
    expect(find.textContaining('Active (0)'), findsOneWidget);

    await tester.enterText(find.byType(TextField), 'clay');
    await tester.pumpAndSettle();
    expect(find.textContaining('Active (1)'), findsOneWidget);

    await tester.enterText(find.byType(TextField), 'zzz-nothing');
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Clear search'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Active (1)'), findsOneWidget);
  });
}
