import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:madebyhands/features/buyer/domain/entities/product.dart';
import 'package:madebyhands/features/buyer/presentation/bloc/buyer_bloc.dart';
import 'package:madebyhands/features/buyer/presentation/theme/buyer_theme.dart';
import 'package:madebyhands/features/web/web_icons.dart';
import 'package:madebyhands/features/web/web_kit.dart';

/// Tints behind products without a photo, picked by category.
const _tints = [
  Color(0xFFF4E6CF),
  Color(0xFFEAD9C6),
  Color(0xFFF6DCCF),
  Color(0xFFEDE3D3),
  Color(0xFFF1E4D6),
  Color(0xFFE8DCC9),
];

/// A product photo that fills its box, or the product's initials.
class WebProductPhoto extends StatelessWidget {
  final Product product;

  /// Which photo to show.
  final int index;

  const WebProductPhoto(this.product, {super.key, this.index = 0});

  @override
  Widget build(BuildContext context) {
    final key = product.allCategories.firstOrNull ?? product.id;
    var hash = 0;
    for (final unit in key.codeUnits) {
      hash = (hash * 31 + unit) % 9973;
    }
    final initials = Center(
      child: Text(
        product.name.characters.take(2).toString().toUpperCase(),
        style: webDisplay(30, color: BuyerColors.maroon.withValues(alpha: 0.4)),
      ),
    );
    final url = index < product.images.length ? product.images[index] : '';
    return ColoredBox(
      color: _tints[hash % _tints.length],
      child: SizedBox.expand(
        child: url.isEmpty
            ? initials
            : Image.network(
                url,
                fit: BoxFit.cover,
                errorBuilder: (_, _, _) => initials,
              ),
      ),
    );
  }
}

/// A product in a grid: tall photo, name, maker, price and stars.
class WebProductCard extends StatelessWidget {
  final Product product;
  final bool isSaved;
  final VoidCallback onTap;

  /// Null hides the heart, e.g. when a creator looks at their own store.
  final VoidCallback? onSave;

  const WebProductCard({
    super.key,
    required this.product,
    required this.onTap,
    this.isSaved = false,
    this.onSave,
  });

  @override
  Widget build(BuildContext context) => Stack(
    children: [
      WebHover(
        onTap: onTap,
        label: product.name,
        builder: (_, hovering) => Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            AspectRatio(
              aspectRatio: 4 / 5,
              child: Container(
                clipBehavior: Clip.antiAlias,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(20),
                ),
                foregroundDecoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: BuyerColors.line),
                ),
                child: Stack(
                  children: [
                    Positioned.fill(
                      child: AnimatedScale(
                        scale: hovering ? 1.04 : 1,
                        duration: const Duration(milliseconds: 400),
                        curve: Curves.easeOut,
                        child: WebProductPhoto(product),
                      ),
                    ),
                    if (!product.inStock)
                      Positioned(
                        left: 12,
                        top: 12,
                        child: WebPill(
                          'Out of stock',
                          background: BuyerColors.ink.withValues(alpha: 0.85),
                          color: BuyerColors.paper,
                        ),
                      ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 12),
            Text(
              product.name,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: webSans(
                13.5,
                height: 1.375,
                color: BuyerColors.ink,
                weight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              product.artisan,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: webSans(12, color: BuyerColors.muted),
            ),
            const SizedBox(height: 6),
            Row(
              children: [
                Expanded(
                  child: Text(
                    rupees(product.price),
                    style: webSans(
                      13.5,
                      color: BuyerColors.maroon,
                      weight: FontWeight.w700,
                    ),
                  ),
                ),
                WebStars(product.rating),
              ],
            ),
          ],
        ),
      ),
      if (onSave != null)
        Positioned(
          right: 12,
          top: 12,
          child: Tooltip(
            message: isSaved ? 'Remove from wishlist' : 'Save to wishlist',
            child: WebHover(
              onTap: onSave,
              builder: (_, hovering) => Container(
                width: 36,
                height: 36,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: BuyerColors.card.withValues(alpha: hovering ? 1 : 0.9),
                  shape: BoxShape.circle,
                  border: Border.all(color: BuyerColors.line),
                ),
                child: WebIcon(
                  WebGlyph.heart,
                  size: 16,
                  filled: isSaved,
                  color: BuyerColors.maroon.withValues(
                    alpha: isSaved ? 1 : 0.7,
                  ),
                ),
              ),
            ),
          ),
        ),
    ],
  );
}

/// Products in columns. Long lists grow as the page is scrolled, so a big
/// catalogue does not load every photo at once.
class WebProductGrid extends StatefulWidget {
  final List<Product> products;
  final int columns;
  final ValueChanged<Product> onTap;

  /// Null hides the hearts.
  final String? userId;

  const WebProductGrid({
    super.key,
    required this.products,
    this.columns = 4,
    required this.onTap,
    required this.userId,
  });

  @override
  State<WebProductGrid> createState() => _WebProductGridState();
}

class _WebProductGridState extends State<WebProductGrid> {
  static const _step = 24;
  int _shown = _step;
  ScrollPosition? _position;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _position?.removeListener(_grow);
    _position = Scrollable.maybeOf(context)?.position?..addListener(_grow);
  }

  @override
  void dispose() {
    _position?.removeListener(_grow);
    super.dispose();
  }

  void _grow() {
    if (_shown < widget.products.length && _position!.extentAfter < 1600) {
      setState(() => _shown += _step);
    }
  }

  @override
  Widget build(BuildContext context) {
    final userId = widget.userId;
    final shown = widget.products.take(_shown);
    if (userId == null) {
      return WebGrid(
        columns: widget.columns,
        rowGap: 32,
        children: [
          for (final product in shown)
            WebProductCard(
              product: product,
              onTap: () => widget.onTap(product),
            ),
        ],
      );
    }
    return BlocSelector<BuyerBloc, BuyerState, Set<String>>(
      selector: (state) => state.favoriteIds,
      builder: (context, saved) => WebGrid(
        columns: widget.columns,
        rowGap: 32,
        children: [
          for (final product in shown)
            WebProductCard(
              product: product,
              isSaved: saved.contains(product.id),
              onTap: () => widget.onTap(product),
              onSave: () => context.read<BuyerBloc>().add(
                BuyerToggleFavorite(userId: userId, product: product),
              ),
            ),
        ],
      ),
    );
  }
}
