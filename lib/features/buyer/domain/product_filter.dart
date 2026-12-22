import 'package:madebyhands/core/constants/product_categories.dart';
import 'package:madebyhands/features/buyer/domain/entities/product.dart';

/// The orders a buyer can sort products in.
enum ProductSort {
  recommended('Recommended'),
  priceLowToHigh('Price: low to high'),
  priceHighToLow('Price: high to low'),
  newest('Newest first'),
  popular('Most popular');

  final String label;
  const ProductSort(this.label);

  int _compare(Product a, Product b) => switch (this) {
    recommended => 0,
    priceLowToHigh => a.price.compareTo(b.price),
    priceHighToLow => b.price.compareTo(a.price),
    newest => _millis(b).compareTo(_millis(a)),
    popular => _popularity(b).compareTo(_popularity(a)),
  };

  static int _millis(Product product) =>
      product.createdAt?.millisecondsSinceEpoch ?? 0;

  /// An order says more than a wishlist save.
  static int _popularity(Product product) =>
      product.orderCount * 3 + product.wishlistCount;
}

/// Price bands in whole rupees; [max] is included.
enum PriceRange {
  any('Any price', 0, null),
  under500('Under ₹500', 0, 499),
  from500('₹500 – ₹999', 500, 999),
  from1000('₹1,000 – ₹2,499', 1000, 2499),
  from2500('₹2,500 and above', 2500, null);

  final String label;
  final int min;
  final int? max;
  const PriceRange(this.label, this.min, this.max);

  bool contains(int price) => price >= min && (max == null || price <= max!);
}

/// What the buyer chose on the Shop and category screens.
class ProductFilter {
  final ProductSort sort;
  final Set<String> categories;
  final PriceRange price;
  final bool inStockOnly;
  final bool customizableOnly;

  const ProductFilter({
    this.sort = ProductSort.recommended,
    this.categories = const {},
    this.price = PriceRange.any,
    this.inStockOnly = false,
    this.customizableOnly = false,
  });

  ProductFilter copyWith({
    ProductSort? sort,
    Set<String>? categories,
    PriceRange? price,
    bool? inStockOnly,
    bool? customizableOnly,
  }) => ProductFilter(
    sort: sort ?? this.sort,
    categories: categories ?? this.categories,
    price: price ?? this.price,
    inStockOnly: inStockOnly ?? this.inStockOnly,
    customizableOnly: customizableOnly ?? this.customizableOnly,
  );

  /// Choices made in the filter sheet, shown as "Filter (2)". Sorting and
  /// "In stock" have their own buttons.
  int get sheetCount =>
      categories.length +
      (price == PriceRange.any ? 0 : 1) +
      (customizableOnly ? 1 : 0);

  /// The same sort order and "In stock" choice without the sheet's filters.
  ProductFilter clearSheet() =>
      ProductFilter(sort: sort, inStockOnly: inStockOnly);

  bool matches(Product product) =>
      price.contains(product.price) &&
      (!inStockOnly || product.inStock) &&
      (!customizableOnly || product.isCustomizable) &&
      (categories.isEmpty ||
          categories.any(
            (category) =>
                productMatchesCategory(product.allCategories, category),
          ));

  /// The matching products in the chosen order. Products that tie keep the
  /// order they came in.
  List<Product> apply(Iterable<Product> products) {
    final matching = products.where(matches).indexed.toList()
      ..sort((a, b) {
        final order = sort._compare(a.$2, b.$2);
        return order != 0 ? order : a.$1.compareTo(b.$1);
      });
    return [for (final (_, product) in matching) product];
  }
}
