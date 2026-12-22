import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:madebyhands/core/theme/app_theme.dart';
import 'package:madebyhands/core/widgets/list_search_field.dart';
import 'package:madebyhands/features/buyer/data/mock_buyer_repository.dart';
import 'package:madebyhands/features/buyer/domain/entities/product.dart';
import 'package:madebyhands/features/buyer/domain/product_filter.dart';
import 'package:madebyhands/features/buyer/presentation/bloc/buyer_bloc.dart';
import 'package:madebyhands/features/buyer/presentation/pages/category_details_page.dart';
import 'package:madebyhands/features/buyer/presentation/views/saved_tab.dart';
import 'package:madebyhands/features/buyer/presentation/views/search_tab.dart';
import 'package:madebyhands/features/buyer/presentation/widgets/product_card.dart';
import 'package:shared_preferences/shared_preferences.dart';

const _pottery = 'Pottery, Ceramics, Clay & Sculpture';

Product _product(
  String id,
  int price, {
  int day = 1,
  int orders = 0,
  int saves = 0,
  bool customizable = false,
  int stock = 3,
}) => Product(
  id: id,
  name: id,
  artisan: 'Asha',
  category: _pottery,
  description: '',
  price: price,
  rating: 0,
  color: Colors.brown,
  icon: Icons.local_florist,
  stock: stock,
  isCustomizable: customizable,
  orderCount: orders,
  wishlistCount: saves,
  createdAt: DateTime(2026, 12, day),
);

final _catalogue = [
  _product('Bowl', 500, day: 2, saves: 2),
  _product('Vase', 2499, day: 5, customizable: true),
  _product('Cup', 499, day: 1, orders: 1),
  _product('Lamp', 2500, day: 9, stock: 0),
];

List<String> _names(ProductFilter filter) => [
  for (final product in filter.apply(_catalogue)) product.name,
];

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  test('sorts by price, date and popularity', () {
    expect(_names(const ProductFilter()), ['Bowl', 'Vase', 'Cup', 'Lamp']);
    expect(_names(const ProductFilter(sort: ProductSort.priceLowToHigh)), [
      'Cup',
      'Bowl',
      'Vase',
      'Lamp',
    ]);
    expect(_names(const ProductFilter(sort: ProductSort.priceHighToLow)), [
      'Lamp',
      'Vase',
      'Bowl',
      'Cup',
    ]);
    expect(_names(const ProductFilter(sort: ProductSort.newest)), [
      'Lamp',
      'Vase',
      'Bowl',
      'Cup',
    ]);
    // One order counts for more than two saves; ties keep their order.
    expect(_names(const ProductFilter(sort: ProductSort.popular)), [
      'Cup',
      'Bowl',
      'Vase',
      'Lamp',
    ]);
  });

  test('every price falls in exactly one range', () {
    for (final price in [0, 499, 500, 999, 1000, 2499, 2500, 90000]) {
      expect(
        PriceRange.values.skip(1).where((range) => range.contains(price)),
        hasLength(1),
        reason: '$price',
      );
    }
  });

  test('filters combine, and clearing keeps the sort order', () {
    const filter = ProductFilter(
      sort: ProductSort.priceLowToHigh,
      price: PriceRange.from1000,
      customizableOnly: true,
      inStockOnly: true,
      categories: {_pottery},
    );
    expect(_names(filter), ['Vase']);
    expect(filter.sheetCount, 3);
    final cleared = filter.clearSheet();
    expect(cleared.sheetCount, 0);
    expect(cleared.sort, ProductSort.priceLowToHigh);
    expect(cleared.inStockOnly, isTrue);
  });

  test('order search uses the visible number, not the hidden part', () {
    bool found(String query) =>
        matchesSearch(query, ['Asha', orderNumber('raviXYZ00aa11BB22')]);
    expect(found('#11bb22'), isTrue);
    expect(found(' AA11BB22 '), isTrue);
    expect(found('ravi'), isFalse);
    expect(found(''), isTrue);
  });

  Future<void> open(WidgetTester tester, Widget page) async {
    tester.view.physicalSize = const Size(420, 1800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.lightThemeMode,
        home: BlocProvider(
          create: (_) =>
              BuyerBloc(repository: MockBuyerRepository(products: _catalogue))
                ..add(BuyerWatchProducts()),
          child: page,
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  List<String> shown(WidgetTester tester) => [
    for (final card in tester.widgetList<ProductCard>(find.byType(ProductCard)))
      card.product.name,
  ];

  final pages = <String, Widget>{
    'Shop': Scaffold(
      body: SearchTab(userId: 'b1', onProductTap: (_) {}),
    ),
    'Category page': CategoryDetailsPage(
      categoryTitle: _pottery,
      userId: 'b1',
      onProductTap: (_) {},
      onOpenCart: () {},
    ),
  };
  for (final MapEntry(key: name, value: page) in pages.entries) {
    testWidgets('$name sorts by price and filters by price range', (
      tester,
    ) async {
      await open(tester, page);
      await tester.tap(find.text('Sort'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Price: high to low'));
      await tester.pumpAndSettle();
      expect(shown(tester), ['Lamp', 'Vase', 'Bowl', 'Cup']);

      await tester.tap(find.text('Filter'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Under ₹500'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Apply (1)'));
      await tester.pumpAndSettle();
      expect(shown(tester), ['Cup']);
      expect(find.text('Filter (1)'), findsOneWidget);

      await tester.tap(find.text('Clear'));
      await tester.pumpAndSettle();
      expect(shown(tester), ['Lamp', 'Vase', 'Bowl', 'Cup']);
    });
  }

  testWidgets('the wishlist can be searched', (tester) async {
    await open(
      tester,
      Scaffold(
        body: SavedTab(userId: 'b1', onProductTap: (_) {}, onBrowse: () {}),
      ),
    );
    final bloc = tester.element(find.byType(SavedTab)).read<BuyerBloc>();
    for (final product in _catalogue.take(2)) {
      bloc.add(BuyerToggleFavorite(userId: 'b1', product: product));
      await tester.pumpAndSettle();
    }
    expect(shown(tester), ['Bowl', 'Vase']);
    await tester.enterText(find.byType(TextField), 'vas');
    await tester.pumpAndSettle();
    expect(shown(tester), ['Vase']);
    await tester.enterText(find.byType(TextField), 'zzz');
    await tester.pumpAndSettle();
    expect(find.text('No pieces found'), findsOneWidget);
  });
}
