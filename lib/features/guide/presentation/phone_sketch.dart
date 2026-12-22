import 'package:flutter/material.dart';
import 'package:madebyhands/features/buyer/presentation/theme/buyer_theme.dart';
import 'package:madebyhands/features/guide/domain/guide_content.dart';
import 'package:madebyhands/features/guide/domain/guide_tasks.dart';

/// Draws a [Sketch] as a small phone. The caption next to it carries the
/// meaning, so screen readers skip the drawing.
class PhoneSketch extends StatelessWidget {
  final Sketch sketch;
  final GuideAudience audience;

  const PhoneSketch({super.key, required this.sketch, required this.audience});

  static const _buyerTabs = [
    (Icons.home_outlined, 'Home'),
    (Icons.search, 'Shop'),
    (Icons.favorite_border, 'Wishlist'),
    (Icons.shopping_bag_outlined, 'Cart'),
    (Icons.person_outline, 'Account'),
  ];
  static const _creatorTabs = [
    (Icons.dashboard_outlined, 'Dashboard'),
    (Icons.inventory_2_outlined, 'Products'),
    (Icons.shopping_bag_outlined, 'Orders'),
    (Icons.payments_outlined, 'Earnings'),
    (Icons.person_outline, 'Profile'),
  ];

  @override
  Widget build(BuildContext context) {
    final tabs = audience == GuideAudience.creator ? _creatorTabs : _buyerTabs;
    return ExcludeSemantics(
      child: MediaQuery.withNoTextScaling(
        child: Container(
          width: 250,
          height: 340,
          padding: const EdgeInsets.all(7),
          decoration: BoxDecoration(
            color: BuyerColors.ink,
            borderRadius: BorderRadius.circular(30),
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(24),
            child: ColoredBox(
              color: BuyerColors.paper,
              child: Column(
                children: [
                  Container(
                    width: double.infinity,
                    color: BuyerColors.blush,
                    padding: const EdgeInsets.fromLTRB(14, 14, 14, 10),
                    child: Text(
                      sketch.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w800,
                        color: BuyerColors.maroonDeep,
                      ),
                    ),
                  ),
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(12, 14, 12, 0),
                      child: Column(
                        children: [
                          for (final item in sketch.items) _framed(item),
                        ],
                      ),
                    ),
                  ),
                  if (sketch.tab case final selected?)
                    Container(
                      color: BuyerColors.card,
                      padding: const EdgeInsets.symmetric(vertical: 7),
                      child: Row(
                        children: [
                          for (var i = 0; i < tabs.length; i++)
                            Expanded(child: _tab(tabs[i], i == selected)),
                        ],
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _tab((IconData, String) tab, bool selected) {
    final color = selected ? BuyerColors.maroon : BuyerColors.muted;
    return Column(
      children: [
        Icon(tab.$1, size: 17, color: color),
        const SizedBox(height: 2),
        Text(
          tab.$2,
          maxLines: 1,
          style: TextStyle(
            fontSize: 7.5,
            fontWeight: selected ? FontWeight.w800 : FontWeight.w500,
            color: color,
          ),
        ),
      ],
    );
  }

  /// Space around a row, with a gold ring and a pointing hand when it is the
  /// thing to tap.
  Widget _framed(SketchItem item) {
    final row = _row(item);
    return Padding(
      padding: const EdgeInsets.only(bottom: 5),
      child: !item.hot
          ? Padding(padding: const EdgeInsets.all(4), child: row)
          : Stack(
              clipBehavior: Clip.none,
              children: [
                Container(
                  padding: const EdgeInsets.all(2),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: BuyerColors.star, width: 2),
                  ),
                  child: row,
                ),
                const Positioned(
                  right: 30,
                  bottom: 1,
                  child: CircleAvatar(
                    radius: 12,
                    backgroundColor: BuyerColors.star,
                    child: Icon(
                      Icons.touch_app,
                      size: 17,
                      color: BuyerColors.ink,
                    ),
                  ),
                ),
              ],
            ),
    );
  }

  Widget _row(SketchItem item) => switch (item) {
    SketchField(:final label, :final icon) => _box(
      Row(
        children: [
          Expanded(child: _text(label, color: BuyerColors.muted)),
          if (icon != null) Icon(icon, size: 15, color: BuyerColors.maroon),
        ],
      ),
      color: BuyerColors.field,
    ),
    SketchRow(:final icon, :final label, :final trailing) => _box(
      Row(
        children: [
          Icon(icon, size: 16, color: BuyerColors.maroon),
          const SizedBox(width: 8),
          Expanded(child: _text(label, weight: FontWeight.w700)),
          if (trailing != null)
            Icon(trailing, size: 16, color: BuyerColors.maroon),
        ],
      ),
    ),
    SketchButton(:final label, :final outlined) => _box(
      Center(
        child: _text(
          label,
          weight: FontWeight.w800,
          color: outlined ? BuyerColors.maroon : Colors.white,
        ),
      ),
      color: outlined ? BuyerColors.card : BuyerColors.maroon,
      border: BuyerColors.maroon,
    ),
    SketchPhotos(:final count) => Row(
      children: [
        for (var i = 0; i < count; i++) ...[
          if (i > 0) const SizedBox(width: 6),
          Expanded(
            child: Container(
              height: count == 1 ? 74 : 56,
              decoration: BoxDecoration(
                color: BuyerColors.clay,
                borderRadius: BorderRadius.circular(11),
              ),
              child: const Icon(Icons.image_outlined, color: BuyerColors.gold),
            ),
          ),
        ],
      ],
    ),
    SketchChips(:final labels, :final selected) => Row(
      children: [
        for (var i = 0; i < labels.length; i++) ...[
          if (i > 0) const SizedBox(width: 5),
          Expanded(
            child: Container(
              height: 28,
              padding: const EdgeInsets.symmetric(horizontal: 4),
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: i == selected ? BuyerColors.maroon : BuyerColors.card,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: BuyerColors.line),
              ),
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: _text(
                  labels[i],
                  size: 9.5,
                  weight: FontWeight.w700,
                  color: i == selected ? Colors.white : BuyerColors.maroon,
                ),
              ),
            ),
          ),
        ],
      ],
    ),
    SketchProgress(:final labels, :final done) => _box(
      Row(
        children: [
          for (var i = 0; i < labels.length; i++)
            Expanded(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    i <= done ? Icons.check_circle : Icons.circle_outlined,
                    size: 16,
                    color: i <= done ? BuyerColors.maroon : BuyerColors.muted,
                  ),
                  const SizedBox(height: 3),
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    child: _text(labels[i], size: 8),
                  ),
                ],
              ),
            ),
        ],
      ),
      height: 50,
    ),
    SketchStars() => _box(
      Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          for (var i = 0; i < 5; i++)
            Icon(
              i < 4 ? Icons.star : Icons.star_border,
              size: 22,
              color: BuyerColors.star,
            ),
        ],
      ),
    ),
    SketchNote(:final text) => Align(
      alignment: Alignment.centerLeft,
      child: _text(text, color: BuyerColors.body, weight: FontWeight.w700),
    ),
  };

  Widget _box(
    Widget child, {
    Color color = BuyerColors.card,
    Color border = BuyerColors.line,
    double height = 34,
  }) => Container(
    height: height,
    padding: const EdgeInsets.symmetric(horizontal: 10),
    decoration: BoxDecoration(
      color: color,
      borderRadius: BorderRadius.circular(11),
      border: Border.all(color: border),
    ),
    alignment: Alignment.center,
    child: child,
  );

  static Widget _text(
    String text, {
    Color color = BuyerColors.ink,
    FontWeight weight = FontWeight.w500,
    double size = 10.5,
  }) => Text(
    text,
    maxLines: 1,
    overflow: TextOverflow.ellipsis,
    style: TextStyle(fontSize: size, fontWeight: weight, color: color),
  );
}
