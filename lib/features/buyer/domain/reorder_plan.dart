import 'dart:math' as math;

import 'package:madebyhands/features/buyer/domain/entities/buyer_order.dart';
import 'package:madebyhands/features/buyer/domain/entities/product.dart';

/// One product to put back in the cart.
class ReorderLine {
  final Product product;
  final int quantity;

  /// The options chosen last time that still exist on the product.
  final ProductCustomizationSelection selection;

  const ReorderLine({
    required this.product,
    required this.quantity,
    this.selection = const ProductCustomizationSelection(),
  });
}

/// What "Reorder" will do for a past order: which items go back in the cart,
/// which can no longer be bought, and which need their options chosen again.
class ReorderPlan {
  final List<ReorderLine> lines;

  /// Names of items that are sold out, hidden or gone.
  final List<String> unavailable;

  /// Names of items whose earlier options are no longer offered.
  final List<String> needsOptions;

  const ReorderPlan({
    this.lines = const [],
    this.unavailable = const [],
    this.needsOptions = const [],
  });

  bool get isEmpty => lines.isEmpty;

  /// Works out the plan from the live [products] and the current
  /// [cartQuantities]. Quantities are never lowered below what the cart
  /// already holds, so pressing Reorder twice does not double anything.
  factory ReorderPlan.from({
    required BuyerOrder order,
    required List<Product> products,
    required Map<String, int> cartQuantities,
  }) {
    final byId = {for (final product in products) product.id: product};
    final lines = <ReorderLine>[];
    final unavailable = <String>[];
    final needsOptions = <String>[];
    final seen = <String>{};

    for (final item in order.items) {
      if (!seen.add(item.productId)) continue;
      final product = byId[item.productId];
      if (product == null || !product.inStock) {
        unavailable.add(item.name);
        continue;
      }
      final wanted = order.items
          .where((other) => other.productId == item.productId)
          .fold<int>(0, (total, other) => total + other.quantity);
      final quantity = math
          .max(cartQuantities[product.id] ?? 0, wanted)
          .clamp(1, product.stock)
          .toInt();

      final values = <String, List<String>>{};
      var droppedOption = false;
      for (final entry in item.customizations.entries) {
        final category = product.customizations
            .where((c) => c.name == entry.key)
            .firstOrNull;
        final stillOffered =
            category != null &&
            (category.options.isEmpty ||
                entry.value.every(category.options.contains));
        if (stillOffered) {
          values[entry.key] = entry.value;
        } else {
          droppedOption = true;
        }
      }
      if (droppedOption) needsOptions.add(item.name);
      final additionalPrice = product.customizations
          .where((c) => values.containsKey(c.name))
          .fold<int>(0, (total, c) => total + c.additionalPrice);
      lines.add(
        ReorderLine(
          product: product,
          quantity: quantity,
          selection: ProductCustomizationSelection(
            values: values,
            additionalPrice: additionalPrice,
          ),
        ),
      );
    }
    return ReorderPlan(
      lines: lines,
      unavailable: unavailable,
      needsOptions: needsOptions,
    );
  }
}
