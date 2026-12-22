import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:madebyhands/features/guide/domain/guide_content.dart';
import 'package:madebyhands/features/guide/presentation/user_guide_page.dart';

void main() {
  test('every guide has sections, and every topic has steps', () {
    for (final audience in GuideAudience.values) {
      final titles = <String>{};
      expect(guideFor(audience), isNotEmpty);
      for (final section in guideFor(audience)) {
        expect(section.topics, isNotEmpty);
        for (final topic in section.topics) {
          expect(topic.steps, isNotEmpty, reason: topic.title);
          expect(titles.add(topic.title), isTrue, reason: topic.title);
        }
      }
    }
  });

  test('search keeps only the topics that contain the words', () {
    final results = searchGuide(GuideAudience.buyer, '  INVOICE ');
    expect(results.single.topics.single.title, 'Download an invoice');
    expect(searchGuide(GuideAudience.buyer, 'zzz'), isEmpty);
  });

  testWidgets('buyers can switch guides, open a topic and search', (
    tester,
  ) async {
    await tester.pumpWidget(const MaterialApp(home: UserGuidePage()));
    expect(find.text('Admin'), findsNothing);
    await tester.tap(find.text('Create your account'));
    await tester.pumpAndSettle();
    expect(find.text('Enter your 10-digit mobile number.'), findsOneWidget);

    await tester.tap(find.text('Selling'));
    await tester.pumpAndSettle();
    expect(find.text('Get verified'), findsOneWidget);

    await tester.enterText(find.byType(TextField), 'zzz');
    await tester.pump();
    expect(find.textContaining('Nothing in this guide'), findsOneWidget);
  });

  testWidgets('every topic opens on a small phone with large text', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(320, 30000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    for (final audience in GuideAudience.values) {
      await tester.pumpWidget(
        MaterialApp(
          home: MediaQuery(
            data: const MediaQueryData(
              size: Size(320, 30000),
              textScaler: TextScaler.linear(1.6),
            ),
            child: Scaffold(
              body: UserGuideView(
                key: ValueKey(audience),
                audiences: GuideAudience.values,
                initialAudience: audience,
              ),
            ),
          ),
        ),
      );
      for (final section in guideFor(audience)) {
        for (final topic in section.topics) {
          await tester.tap(find.text(topic.title));
        }
      }
      await tester.pumpAndSettle();
      final last = guideFor(audience).last.topics.last;
      expect(find.text(last.steps.last), findsOneWidget);
      expect(tester.takeException(), isNull);
    }
  });
}
