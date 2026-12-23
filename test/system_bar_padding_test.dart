import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:madebyhands/core/widgets/system_bar_padding.dart';

void main() {
  const bar = 48.0;
  const size = Size(400, 800);

  Future<void> pump(WidgetTester tester) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    tester.view.padding = const FakeViewPadding(top: 30, bottom: bar);
    tester.view.viewPadding = const FakeViewPadding(top: 30, bottom: bar);
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        builder: (_, child) => SystemBarPadding(child: child!),
        home: Builder(
          builder: (context) => Scaffold(
            body: ListView(
              padding: EdgeInsets.zero,
              reverse: true,
              children: [
                TextButton(
                  onPressed: () => showModalBottomSheet<void>(
                    context: context,
                    builder: (_) => const Align(
                      alignment: Alignment.bottomCenter,
                      child: Text('Last line'),
                    ),
                  ),
                  child: const Text('Last button'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  testWidgets('pages and sheets end above the navigation bar', (tester) async {
    await pump(tester);
    expect(tester.getBottomLeft(find.byType(TextButton)).dy, size.height - bar);
    expect(tester.getTopLeft(find.byType(Scaffold)).dy, 0);

    await tester.tap(find.text('Last button'));
    await tester.pumpAndSettle();
    expect(tester.getBottomLeft(find.text('Last line')).dy, size.height - bar);
  });

  testWidgets('no gap is left above the keyboard', (tester) async {
    await pump(tester);
    tester.view.viewInsets = const FakeViewPadding(bottom: 300);
    tester.view.padding = const FakeViewPadding(top: 30);
    await tester.pump();
    expect(tester.getBottomLeft(find.byType(TextButton)).dy, size.height - 300);
  });
}
