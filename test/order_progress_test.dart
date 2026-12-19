import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:madebyhands/core/theme/app_theme.dart';
import 'package:madebyhands/features/buyer/domain/entities/buyer_order.dart';
import 'package:madebyhands/features/buyer/presentation/pages/order_detail_page.dart';
import 'package:madebyhands/features/orders/domain/order_status.dart';
import 'package:madebyhands/features/orders/presentation/order_photo_gallery.dart';

BuyerOrder _dispatched({List<String> photos = const []}) => BuyerOrder(
  id: 'order-abc12345',
  createdAt: DateTime(2026, 12, 10, 9, 15),
  status: 'in_transit',
  total: 1299,
  items: const [
    BuyerOrderItem(
      productId: 'p1',
      name: 'Clay Vase',
      quantity: 1,
      unitPrice: 1299,
    ),
  ],
  deliveryAddress: '42 MG Road, Indore',
  carrierName: 'Blue Dart',
  consignmentNumber: 'BD998877',
  dispatchPhotos: photos,
  statusTimes: {
    'confirmed': DateTime(2026, 12, 10, 11, 30),
    'processing': DateTime(2026, 12, 11, 10),
    'in_transit': DateTime(2026, 12, 11, 16, 45),
  },
);

Future<void> _open(WidgetTester tester, BuyerOrder order) async {
  tester.view.physicalSize = const Size(390, 1400);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    MaterialApp(
      theme: AppTheme.lightThemeMode,
      home: OrderDetailPage(order: order),
    ),
  );
  await tester.pump();
}

void main() {
  testWidgets('each reached step shows when it happened', (tester) async {
    await _open(tester, _dispatched());
    expect(find.text('10 Dec, 9:15 AM'), findsOneWidget); // placed
    expect(find.text('10 Dec, 11:30 AM'), findsOneWidget); // confirmed
    expect(find.text('11 Dec, 4:45 PM'), findsOneWidget); // dispatched
    expect(tester.takeException(), isNull);
  });

  testWidgets('the tracking number can be copied in one tap', (tester) async {
    String? copied;
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      (call) async {
        if (call.method == 'Clipboard.setData') {
          copied = (call.arguments as Map)['text'] as String?;
        }
        return null;
      },
    );
    addTearDown(
      () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        null,
      ),
    );
    await _open(tester, _dispatched());
    await tester.tap(find.byTooltip('Copy tracking number'));
    await tester.pump();
    expect(copied, 'BD998877');
    expect(find.text('Tracking number copied'), findsOneWidget);
  });

  testWidgets('packed-item photos are shown when the creator added them', (
    tester,
  ) async {
    await _open(tester, _dispatched());
    expect(find.text('How it was packed'), findsNothing);

    await _open(
      tester,
      _dispatched(
        photos: ['https://example.test/1.jpg', 'https://example.test/2.jpg'],
      ),
    );
    expect(find.text('How it was packed'), findsOneWidget);
    final gallery = tester.widget<OrderPhotoGallery>(
      find.byType(OrderPhotoGallery),
    );
    expect(gallery.photos, hasLength(2));
  });

  test('buyers are only notified about the steps they track', () {
    expect(OrderStatus.buyerPush('Confirmed')?.title, 'Order confirmed');
    expect(OrderStatus.buyerPush('In-Transit')?.title, 'Order dispatched');
    expect(
      OrderStatus.buyerPush('Out for Delivery')?.title,
      'Out for delivery',
    );
    expect(OrderStatus.buyerPush('Delivered')?.title, 'Order delivered');
    expect(OrderStatus.buyerPush('Processing'), isNull);
    expect(OrderStatus.buyerPush('Shipped'), isNull);
  });

  test('creators go from shipped straight to delivered', () {
    expect(OrderStatus.next('Shipped'), OrderStatus.delivered);
    // Orders that already hold the old status can still be finished.
    expect(OrderStatus.next('Out for Delivery'), OrderStatus.delivered);
    expect(OrderStatus.next('Delivered'), isNull);
    expect(OrderStatus.next('Confirmed'), OrderStatus.processing);
  });
}
