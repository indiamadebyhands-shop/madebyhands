import 'package:flutter/material.dart';

/// Number cards two in a row on a phone and four in a row on wider screens.
/// The height follows the text size, so nothing is cut off.
class AdminStatGrid extends StatelessWidget {
  final List<Widget> children;

  const AdminStatGrid({super.key, required this.children});

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) => GridView(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: constraints.maxWidth >= 640 ? 4 : 2,
        crossAxisSpacing: 15,
        mainAxisSpacing: 15,
        mainAxisExtent: 62 + MediaQuery.textScalerOf(context).scale(64),
      ),
      children: children,
    ),
  );
}
