import 'package:flutter/material.dart';
import 'package:madebyhands/features/buyer/domain/product_filter.dart';
import 'package:madebyhands/features/buyer/presentation/theme/buyer_theme.dart';
import 'package:madebyhands/features/buyer/presentation/widgets/buyer_heading.dart';
import 'package:madebyhands/features/buyer/presentation/widgets/product_card.dart';

/// Sort, Filter and In stock, side by side, wrapping on small phones.
class ProductFilterBar extends StatelessWidget {
  final ProductFilter filter;

  /// Categories offered in the sheet; empty on a page that already is one.
  final List<String> categories;
  final ValueChanged<ProductFilter> onChanged;

  const ProductFilterBar({
    super.key,
    required this.filter,
    this.categories = const [],
    required this.onChanged,
  });

  static ButtonStyle _style(bool active) => OutlinedButton.styleFrom(
    minimumSize: const Size(0, 40),
    padding: const EdgeInsets.symmetric(horizontal: 14),
    backgroundColor: active ? BuyerColors.blush : null,
    side: const BorderSide(color: BuyerColors.gold, width: 1.1),
  );

  @override
  Widget build(BuildContext context) => Wrap(
    spacing: 8,
    runSpacing: 6,
    crossAxisAlignment: WrapCrossAlignment.center,
    children: [
      MenuAnchor(
        builder: (context, menu, _) => OutlinedButton.icon(
          onPressed: () => menu.isOpen ? menu.close() : menu.open(),
          icon: const Icon(Icons.swap_vert, size: 18),
          label: Text(
            filter.sort == ProductSort.recommended ? 'Sort' : filter.sort.label,
          ),
          style: _style(filter.sort != ProductSort.recommended),
        ),
        menuChildren: [
          for (final sort in ProductSort.values)
            MenuItemButton(
              leadingIcon: Icon(
                Icons.check,
                size: 18,
                color: sort == filter.sort
                    ? BuyerColors.maroon
                    : Colors.transparent,
              ),
              onPressed: () => onChanged(filter.copyWith(sort: sort)),
              child: Text(sort.label),
            ),
        ],
      ),
      OutlinedButton.icon(
        onPressed: () async {
          final choice = await showProductFilterSheet(
            context,
            filter: filter,
            categories: categories,
          );
          if (choice != null) onChanged(choice);
        },
        icon: const Icon(Icons.tune, size: 18),
        label: Text(
          filter.sheetCount == 0 ? 'Filter' : 'Filter (${filter.sheetCount})',
        ),
        style: _style(filter.sheetCount > 0),
      ),
      InStockFilterChip(
        selected: filter.inStockOnly,
        onChanged: (value) => onChanged(filter.copyWith(inStockOnly: value)),
      ),
      if (filter.sheetCount > 0)
        TextButton(
          onPressed: () => onChanged(filter.clearSheet()),
          child: const Text('Clear'),
        ),
    ],
  );
}

/// Opens the filter sheet. Returns the new filter, or null when it was closed
/// without applying.
Future<ProductFilter?> showProductFilterSheet(
  BuildContext context, {
  required ProductFilter filter,
  required List<String> categories,
}) => showModalBottomSheet<ProductFilter>(
  context: context,
  useRootNavigator: true,
  isScrollControlled: true,
  useSafeArea: true,
  builder: (_) => _FilterSheet(initial: filter, categories: categories),
);

class _FilterSheet extends StatefulWidget {
  final ProductFilter initial;
  final List<String> categories;

  const _FilterSheet({required this.initial, required this.categories});

  @override
  State<_FilterSheet> createState() => _FilterSheetState();
}

class _FilterSheetState extends State<_FilterSheet> {
  late ProductFilter _draft = widget.initial;

  void _toggleCategory(String category, bool selected) => setState(() {
    final categories = {..._draft.categories};
    selected ? categories.add(category) : categories.remove(category);
    _draft = _draft.copyWith(categories: categories);
  });

  @override
  Widget build(BuildContext context) {
    final body = [
      const _SheetHeading('Price'),
      Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20),
        child: Wrap(
          spacing: 8,
          runSpacing: 4,
          children: [
            for (final price in PriceRange.values)
              ChoiceChip(
                label: Text(price.label),
                selected: _draft.price == price,
                showCheckmark: false,
                selectedColor: BuyerColors.maroon,
                backgroundColor: BuyerColors.card,
                side: const BorderSide(color: BuyerColors.gold),
                labelStyle: TextStyle(
                  fontWeight: FontWeight.w600,
                  color: _draft.price == price
                      ? Colors.white
                      : BuyerColors.maroon,
                ),
                onSelected: (_) =>
                    setState(() => _draft = _draft.copyWith(price: price)),
              ),
          ],
        ),
      ),
      const SizedBox(height: 8),
      SwitchListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 20),
        title: const Text(
          'Can be customised',
          style: TextStyle(fontWeight: FontWeight.w600),
        ),
        value: _draft.customizableOnly,
        onChanged: (value) =>
            setState(() => _draft = _draft.copyWith(customizableOnly: value)),
      ),
      if (widget.categories.isNotEmpty) ...[
        const _SheetHeading('Category'),
        for (final category in widget.categories)
          CheckboxListTile(
            value: _draft.categories.contains(category),
            title: Text(
              category,
              style: const TextStyle(fontWeight: FontWeight.w600),
            ),
            controlAffinity: ListTileControlAffinity.leading,
            onChanged: (selected) =>
                _toggleCategory(category, selected ?? false),
          ),
      ],
      const SizedBox(height: 8),
    ];
    return Theme(
      data: BuyerTheme.data,
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.sizeOf(context).height * 0.88,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 14, 12, 8),
              child: Row(
                children: [
                  const Expanded(
                    child: BuyerHeading('Filter products', size: 19),
                  ),
                  IconButton(
                    tooltip: 'Close filters',
                    onPressed: () => Navigator.pop(context),
                    icon: const Icon(Icons.close),
                  ),
                ],
              ),
            ),
            const Divider(height: 1),
            Flexible(
              child: SingleChildScrollView(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: body,
                ),
              ),
            ),
            const Divider(height: 1),
            Padding(
              padding: EdgeInsets.fromLTRB(
                20,
                12,
                20,
                20 + MediaQuery.paddingOf(context).bottom,
              ),
              child: Row(
                children: [
                  TextButton(
                    onPressed: () =>
                        setState(() => _draft = _draft.clearSheet()),
                    child: const Text('Clear all'),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: FilledButton(
                      onPressed: () => Navigator.pop(context, _draft),
                      child: Text(
                        _draft.sheetCount == 0
                            ? 'Show all products'
                            : 'Apply (${_draft.sheetCount})',
                        textAlign: TextAlign.center,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SheetHeading extends StatelessWidget {
  final String text;

  const _SheetHeading(this.text);

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(20, 16, 20, 8),
    child: BuyerHeading(text, size: 15),
  );
}
