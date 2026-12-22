import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';

/// Keeps a page readable on tablets, laptops and monitors: [child] fills the
/// screen up to [maxWidth] and is centred beyond that. On a phone it changes
/// nothing. Turning the mouse wheel over the empty sides scrolls the page.
class PageWidth extends StatelessWidget {
  /// Forms, lists and text.
  static const double reading = 760;

  /// Dashboards.
  static const double dashboard = 1100;

  /// Product grids.
  static const double grid = 1280;

  final double maxWidth;
  final Widget child;

  const PageWidth({super.key, this.maxWidth = reading, required this.child});

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      final side = math.max(0.0, (constraints.maxWidth - maxWidth) / 2);
      return Listener(
        behavior: HitTestBehavior.translucent,
        onPointerSignal: (event) {
          if (event is! PointerScrollEvent) return;
          final x = event.localPosition.dx;
          final right = constraints.maxWidth - side;
          if (x >= side && x <= right) return;
          // Send the same turn of the wheel to the nearest edge of the page.
          final shift = x < side ? side + 24 - x : right - 24 - x;
          scheduleMicrotask(
            () => GestureBinding.instance.handlePointerEvent(
              event.copyWith(position: event.position + Offset(shift, 0)),
            ),
          );
        },
        child: Padding(
          padding: EdgeInsets.symmetric(horizontal: side),
          child: child,
        ),
      );
    },
  );
}

/// Screens at least this wide get laptop layouts (side menu, two columns).
bool isWideScreen(BuildContext context) =>
    MediaQuery.sizeOf(context).width >= 1000;
