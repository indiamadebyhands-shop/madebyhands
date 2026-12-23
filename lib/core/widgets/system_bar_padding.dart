import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

/// Keeps the whole app, with its sheets, dialogs and messages, clear of
/// Android's own navigation bar. Since Android 15 apps are drawn behind that
/// bar, which would otherwise cover the buttons at the bottom of a page.
///
/// Used once, around the app's navigator, so pages need no padding of their
/// own for it. The status bar at the top is left alone: pages draw behind it
/// on purpose.
class SystemBarPadding extends StatelessWidget {
  final Widget child;

  const SystemBarPadding({super.key, required this.child});

  @override
  Widget build(BuildContext context) {
    if (kIsWeb || defaultTargetPlatform != TargetPlatform.android) return child;
    return ColoredBox(
      // Behind the navigation bar.
      color: const Color(0xFFFCF0DE),
      // The bar is at the side when some phones are held sideways.
      child: SafeArea(top: false, child: child),
    );
  }
}
