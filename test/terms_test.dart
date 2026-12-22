import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:madebyhands/core/legal/legal_info.dart';
import 'package:madebyhands/core/legal/terms_text.dart';
import 'package:madebyhands/features/buyer/presentation/pages/buyer_terms_and_conditions_page.dart';
import 'package:madebyhands/features/buyer/presentation/pages/buyer_privacy_policy_page.dart';
import 'package:madebyhands/features/creator/presentation/pages/privacy_policy_page.dart';
import 'package:madebyhands/features/creator/presentation/pages/terms_and_conditions_page.dart';

void main() {
  test('all 22 sections and 125 clauses of the approved terms are present', () {
    expect(termsSections, hasLength(22));
    expect(
      termsSections.fold<int>(0, (total, s) => total + s.clauses.length),
      125,
    );
    for (final section in termsSections) {
      for (var i = 0; i < section.clauses.length; i++) {
        expect(section.clauses[i].number, '${section.number}.${i + 1}');
      }
    }
  });

  test('no placeholder brackets are left in the text', () {
    for (final section in termsSections) {
      for (final clause in section.clauses) {
        final shown = resolveTermsText(clause.text, address: '', phone: '');
        expect(shown, isNot(contains('[')), reason: clause.number);
        expect(shown, isNot(contains('{')), reason: clause.number);
        expect(shown, isNot(contains(r'$')), reason: clause.number);
      }
    }
  });

  test('the address sentence and phone line appear only once they are set', () {
    final first = termsSections.first.clauses.first.text;
    expect(
      resolveTermsText(first, address: '', phone: ''),
      isNot(contains('address for notices')),
    );
    expect(
      resolveTermsText(first, address: '12 Road, Bhubaneswar', phone: ''),
      endsWith('Our address for notices is 12 Road, Bhubaneswar, India.'),
    );
    final officer = termsSections
        .firstWhere((s) => s.number == '21')
        .clauses
        .first
        .text;
    expect(resolveTermsText(officer, phone: ''), isNot(contains('Phone')));
    expect(
      resolveTermsText(officer, phone: '+91 90000 00000'),
      endsWith('Phone: +91 90000 00000'),
    );
    expect(officer, contains(grievanceOfficerEmail));
  });

  test('commissions and custom orders sit between orders and payments', () {
    final titles = termsSections.map((s) => s.title).toList();
    final at = titles.indexOf('Commissions and custom orders');
    expect(titles[at - 1], 'Orders and pricing');
    expect(titles[at + 1], 'Platform fee and payments');
    expect(termsSections[at].number, '7');
    expect(termsSections[at].clauses, hasLength(3));
    expect(
      termsSections[at].clauses.first.text,
      startsWith('Where a buyer commissions a piece'),
    );
  });

  test('every "section N" reference points at the section it means', () {
    String titleOf(String number) =>
        termsSections.firstWhere((s) => s.number == number).title;
    final all = {
      for (final s in termsSections)
        for (final c in s.clauses) c.number: c.text,
    };
    expect(titleOf('15'), 'Complaints and disputes between users');
    expect(all['2.5'], contains('(section 15)'));
    expect(titleOf('11'), 'Creator payouts');
    expect(all['2.6'], contains('(section 11)'));
    expect(titleOf('14'), 'Prohibited conduct');
    expect(all['4.8'], contains('Section 14 lists'));
    expect(titleOf('13'), 'Intellectual property');
    expect(all['4.10'], contains('section 13'));
    expect(titleOf('10'), 'Cancellations, returns and refunds');
    expect(all['5.6'], contains('(section 10)'));
    expect(all['9.3'], contains('section 10'));
    expect(all['8.6'], contains('Section 11 covers'));
    expect(all['12.3'], contains('section 14'));
  });

  test('contact clauses use the official addresses', () {
    final all = termsSections
        .expand((s) => s.clauses)
        .map((c) => c.text)
        .join('\n');
    expect(all, contains('contact@madebyhands.shop'));
    expect(all, contains('reshob@madebyhands.shop'));
  });

  Future<void> openPage(WidgetTester tester, Widget page) async {
    tester.view.physicalSize = const Size(800, 1600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(MaterialApp(home: page));
    await tester.pumpAndSettle();
  }

  testWidgets('the buyer page shows the terms and scrolls to the end', (
    tester,
  ) async {
    await openPage(tester, const BuyerTermsAndConditionsPage());
    expect(find.text('MadeByHands Terms and Conditions'), findsOneWidget);
    expect(find.text('1. WHO WE ARE'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('22. GENERAL'),
      600,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('22. GENERAL'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('the creator page shows the same terms', (tester) async {
    await openPage(tester, const TermsAndConditionsPage());
    expect(find.text('MadeByHands Terms and Conditions'), findsOneWidget);
    expect(find.text('1. WHO WE ARE'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  const approved =
      'MadeByHands ("we", "us", or "our") is a handmade goods marketplace operated by Payal Majumdar and Reshob Roychoudhury as individuals in India. We are not yet registered as a business entity but intend to complete registration as we grow. Our address for notices is Patia, Bhubaneswar, India.';
  for (final (name, page) in <(String, Widget)>[
    ('buyer terms', const BuyerTermsAndConditionsPage()),
    ('creator terms', const TermsAndConditionsPage()),
    ('buyer privacy policy', const BuyerPrivacyPolicyPage()),
    ('creator privacy policy', const PrivacyPolicyPage()),
  ]) {
    testWidgets('the $name says who runs MadeByHands', (tester) async {
      await openPage(tester, page);
      expect(
        find.textContaining(approved, findRichText: true),
        findsOneWidget,
      );
      expect(tester.takeException(), isNull);
    });
  }
}
