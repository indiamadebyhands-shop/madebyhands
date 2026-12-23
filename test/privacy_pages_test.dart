import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:madebyhands/core/legal/privacy_text.dart';
import 'package:madebyhands/core/legal/terms_text.dart';
import 'package:madebyhands/features/buyer/presentation/pages/buyer_privacy_policy_page.dart';
import 'package:madebyhands/features/creator/presentation/pages/privacy_policy_page.dart';

/// The words of a web page, without tags or line breaks.
String _words(String text) => text
    .replaceAll(RegExp('<[^>]*>'), '')
    .replaceAll('&amp;', '&')
    .replaceAll(RegExp(r'\s+'), ' ');

void main() {
  test('the website repeats the whole privacy policy', () {
    final page = _words(File('web/privacy.html').readAsStringSync());
    expect(privacySections, hasLength(19));
    expect(page, contains('Version $privacyVersion'));
    expect(page, contains('Effective $privacyEffectiveDate'));
    expect(page, contains(privacyAppliesTo));
    for (final section in privacySections) {
      expect(page, contains('${section.number}. ${section.title}'));
      for (final clause in section.clauses) {
        final text = resolveTermsText(clause.text);
        expect(page, contains(_words('${clause.number} $text')));
        expect(text, isNot(matches(RegExp(r'[\[{]'))), reason: 'unfilled');
      }
    }
  });

  for (final (name, page) in <(String, Widget)>[
    ('buyer', const BuyerPrivacyPolicyPage()),
    ('creator', const PrivacyPolicyPage()),
  ]) {
    testWidgets('the $name app shows every clause', (tester) async {
      await tester.pumpWidget(MaterialApp(home: page));
      expect(find.text('MadeByHands Privacy Policy'), findsOneWidget);
      for (final section in privacySections) {
        for (final clause in section.clauses) {
          expect(find.text(resolveTermsText(clause.text)), findsOneWidget);
        }
      }
      expect(tester.takeException(), isNull);
    });
  }

  test('the deletion page explains what is deleted and how to ask', () {
    final page = File('web/delete-account.html').readAsStringSync();
    expect(page, contains('mailto:contact@madebyhands.shop'));
    expect(page, contains('href="/privacy"'));
    // Privacy Policy 12.1 and server/accountPurge.js.
    expect(page, contains('after 30 days'));
  });
}
