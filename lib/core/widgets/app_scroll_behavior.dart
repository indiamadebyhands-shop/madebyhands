import 'dart:ui';

import 'package:flutter/material.dart';

/// Lets a mouse or trackpad drag anything that a finger can swipe, such as
/// product photos and stories. Browsers on laptops do not get this by default.
class AppScrollBehavior extends MaterialScrollBehavior {
  const AppScrollBehavior();

  @override
  Set<PointerDeviceKind> get dragDevices => PointerDeviceKind.values.toSet();
}
