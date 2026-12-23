import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:madebyhands/features/buyer/domain/entities/buyer_order.dart';
import 'package:madebyhands/features/buyer/domain/entities/product.dart';
import 'package:madebyhands/features/buyer/domain/reorder_plan.dart';
import 'package:madebyhands/features/creator/presentation/models/product_draft.dart';
import 'package:madebyhands/features/orders/domain/order_status.dart';
import 'package:shared_preferences/shared_preferences.dart';

Product _product(
  String id, {
  int stock = 5,
  bool available = true,
  List<BuyerProductCustomization> customizations = const [],
}) => Product(
  id: id,
  name: 'Product $id',
  artisan: 'Asha',
  category: 'Pottery',
  description: '',
  price: 500,
  rating: 4.5,
  color: Colors.brown,
  icon: Icons.brush,
  stock: stock,
  isAvailable: available,
  customizations: customizations,
);

BuyerOrder _order(List<BuyerOrderItem> items) => BuyerOrder(
  id: 'order-1',
  createdAt: DateTime(2026, 12, 1),
  status: 'Delivered',
  total: 1000,
  items: items,
  deliveryAddress: 'Somewhere',
);

BuyerOrderItem _item(
  String id, {
  int quantity = 1,
  Map<String, List<String>> customizations = const {},
}) => BuyerOrderItem(
  productId: id,
  name: 'Product $id',
  quantity: quantity,
  unitPrice: 500,
  customizations: customizations,
);

void main() {
  group('OrderStatus.isActive', () {
    test('is true for placed and in-progress orders only', () {
      expect(OrderStatus.isActive('Placed'), isTrue);
      expect(OrderStatus.isActive('Confirmed'), isTrue);
      expect(OrderStatus.isActive('Shipped'), isTrue);
      expect(OrderStatus.isActive('Delivered'), isFalse);
      expect(OrderStatus.isActive('Rejected'), isFalse);
      expect(OrderStatus.isActive('Cancelled'), isFalse);
    });
  });

  group('ReorderPlan', () {
    test('adds available items with their quantity', () {
      final plan = ReorderPlan.from(
        order: _order([_item('a', quantity: 2), _item('b')]),
        products: [_product('a'), _product('b')],
        cartQuantities: const {},
      );
      expect(plan.lines.map((l) => (l.product.id, l.quantity)), [
        ('a', 2),
        ('b', 1),
      ]);
      expect(plan.unavailable, isEmpty);
    });

    test('skips sold out, hidden and missing items and names them', () {
      final plan = ReorderPlan.from(
        order: _order([_item('a'), _item('b'), _item('c')]),
        products: [
          _product('a'),
          _product('b', stock: 0),
          _product('c', available: false),
        ],
        cartQuantities: const {},
      );
      expect(plan.lines.map((l) => l.product.id), ['a']);
      expect(plan.unavailable, ['Product b', 'Product c']);
    });

    test('caps the quantity at stock and never lowers the cart', () {
      final capped = ReorderPlan.from(
        order: _order([_item('a', quantity: 9)]),
        products: [_product('a', stock: 3)],
        cartQuantities: const {},
      );
      expect(capped.lines.single.quantity, 3);

      final again = ReorderPlan.from(
        order: _order([_item('a', quantity: 1)]),
        products: [_product('a')],
        cartQuantities: const {'a': 4},
      );
      expect(again.lines.single.quantity, 4);
    });

    test('keeps options that are still offered and flags the rest', () {
      const colour = BuyerProductCustomization(
        name: 'Colour',
        description: '',
        additionalPrice: 50,
        options: ['Red', 'Blue'],
      );
      final kept = ReorderPlan.from(
        order: _order([
          _item('a', customizations: {'Colour': ['Red']}),
        ]),
        products: [_product('a', customizations: [colour])],
        cartQuantities: const {},
      );
      expect(kept.lines.single.selection.values, {'Colour': ['Red']});
      expect(kept.lines.single.selection.additionalPrice, 50);
      expect(kept.needsOptions, isEmpty);

      final gone = ReorderPlan.from(
        order: _order([
          _item('a', customizations: {'Colour': ['Green']}),
        ]),
        products: [_product('a', customizations: [colour])],
        cartQuantities: const {},
      );
      expect(gone.lines.single.selection.isEmpty, isTrue);
      expect(gone.needsOptions, ['Product a']);
    });

    test('is empty when nothing can be bought', () {
      final plan = ReorderPlan.from(
        order: _order([_item('a')]),
        products: const [],
        cartQuantities: const {},
      );
      expect(plan.isEmpty, isTrue);
    });
  });

  group('ProductDraftStore', () {
    setUp(() => SharedPreferences.setMockInitialValues({}));

    test('saves and restores an unfinished product', () async {
      const draft = ProductDraft(
        name: 'Clay Vase',
        price: '1299',
        categories: ['Pottery'],
        isPrinted: true,
        imagePaths: ['/tmp/a.jpg'],
        customizations: [
          ProductDraftCustomization(
            name: 'Colour',
            description: '',
            price: '50',
            isMultipleSelection: false,
            options: ['Red', 'Blue'],
            imagePaths: [],
          ),
        ],
      );
      await ProductDraftStore.save('c1', 'a', draft);
      final loaded = (await ProductDraftStore.load('c1')).single.draft;
      expect(loaded.name, 'Clay Vase');
      expect(loaded.categories, ['Pottery']);
      expect(loaded.isPrinted, isTrue);
      expect(loaded.isFramed, isNull);
      expect(loaded.imagePaths, ['/tmp/a.jpg']);
      expect(loaded.customizations.single.options, ['Red', 'Blue']);
    });

    test('drafts are kept per creator and can be removed', () async {
      await ProductDraftStore.save('c1', 'a', const ProductDraft(name: 'One'));
      expect(await ProductDraftStore.load('c2'), isEmpty);
      await ProductDraftStore.remove('c1', 'a');
      expect(await ProductDraftStore.load('c1'), isEmpty);
    });

    test('several drafts are kept, the latest first', () async {
      await ProductDraftStore.save('c1', 'a', const ProductDraft(name: 'One'));
      await ProductDraftStore.save('c1', 'b', const ProductDraft(name: 'Two'));
      await ProductDraftStore.save('c1', 'a', const ProductDraft(name: 'Uno'));
      final drafts = await ProductDraftStore.load('c1');
      expect(drafts.map((d) => d.draft.name), ['Uno', 'Two']);
      for (var i = 0; i < 12; i++) {
        await ProductDraftStore.save('c1', '$i', ProductDraft(name: '$i'));
      }
      expect(
        await ProductDraftStore.load('c1'),
        hasLength(ProductDraftStore.maxDrafts),
      );
    });

    test('a blank form is not kept', () async {
      await ProductDraftStore.save('c1', 'a', const ProductDraft(name: 'One'));
      await ProductDraftStore.save('c1', 'a', const ProductDraft(name: '  '));
      expect(await ProductDraftStore.load('c1'), isEmpty);
    });

    test('a draft from an earlier version is carried over', () async {
      SharedPreferences.setMockInitialValues({
        'product_draft_c1': jsonEncode(const ProductDraft(name: 'Old').toJson()),
      });
      final old = (await ProductDraftStore.load('c1')).single;
      expect(old.draft.name, 'Old');
      await ProductDraftStore.save('c1', 'b', const ProductDraft(name: 'New'));
      final drafts = await ProductDraftStore.load('c1');
      expect(drafts.map((d) => d.draft.name), ['New', 'Old']);
      await ProductDraftStore.remove('c1', old.id);
      expect(await ProductDraftStore.load('c1'), hasLength(1));
    });

    test('damaged drafts are ignored', () async {
      SharedPreferences.setMockInitialValues({
        'product_drafts_c1': '{not json',
        'product_draft_c1': '[1]',
      });
      expect(await ProductDraftStore.load('c1'), isEmpty);
    });
  });
}
