import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:madebyhands/features/auth/presentation/widgets/account_switch_confirmation.dart';

void main() {
  testWidgets('account switch shows both marketplace accounts', (tester) async {
    bool? result;
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) => TextButton(
            onPressed: () async {
              result = await confirmAccountSwitch(
                context,
                targetSide: 'creator',
                displayName: 'Suhani',
                email: 'suhani@example.com',
              );
            },
            child: const Text('Switch accounts'),
          ),
        ),
      ),
    );

    await tester.tap(find.text('Switch accounts'));
    await tester.pumpAndSettle();
    expect(find.text('Switch accounts'), findsNWidgets(2));
    expect(
      find.text('Choose how you want to use MadeByHands.'),
      findsOneWidget,
    );
    expect(find.text('Buyer account · suhani@example.com'), findsOneWidget);
    expect(find.text('Creator account · suhani@example.com'), findsOneWidget);
    expect(find.byIcon(Icons.check), findsOneWidget);

    await tester.tap(find.text('Buyer account · suhani@example.com'));
    await tester.pumpAndSettle();
    expect(result, isFalse);

    await tester.tap(find.text('Switch accounts'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Creator account · suhani@example.com'));
    await tester.pumpAndSettle();
    expect(result, isTrue);
  });

  testWidgets('new role uses account creation confirmation copy', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) => TextButton(
            onPressed: () => confirmAccountSwitch(
              context,
              targetSide: 'creator',
              isCreatingAccount: true,
            ),
            child: const Text('Make a creator account'),
          ),
        ),
      ),
    );

    await tester.tap(find.text('Make a creator account'));
    await tester.pumpAndSettle();
    expect(find.text('Create creator account?'), findsOneWidget);
    expect(
      find.text(
        'This will add a creator account to the same email address. Continue?',
      ),
      findsOneWidget,
    );
    expect(find.text('Yes create'), findsOneWidget);
  });

  testWidgets('account sheet opens above navigation from a nested tab', (
    tester,
  ) async {
    const navKey = ValueKey('bottom-navigation');
    bool? result;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          bottomNavigationBar: const SizedBox(key: navKey, height: 80),
          body: Navigator(
            onGenerateRoute: (_) => MaterialPageRoute<void>(
              builder: (context) => TextButton(
                onPressed: () async {
                  result = await confirmAccountSwitch(
                    context,
                    targetSide: 'creator',
                  );
                },
                child: const Text('Open account sheet'),
              ),
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('Open account sheet'));
    await tester.pumpAndSettle();

    expect(
      tester.getRect(find.byType(BottomSheet)).bottom,
      tester.getRect(find.byKey(navKey)).bottom,
    );
    await tester.tap(find.text('Creator account'));
    await tester.pumpAndSettle();
    expect(result, isTrue);
    expect(find.text('Open account sheet'), findsOneWidget);
  });

  testWidgets('panel color is applied to the account chooser', (tester) async {
    await tester.binding.setSurfaceSize(const Size(360, 690));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    const maroon = Color(0xFF8B261D);
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) => TextButton(
            onPressed: () => confirmAccountSwitch(
              context,
              targetSide: 'creator',
              confirmColor: maroon,
            ),
            child: const Text('Open'),
          ),
        ),
      ),
    );

    await tester.tap(find.text('Open'));
    await tester.pumpAndSettle();

    expect(find.byIcon(Icons.warning_amber_rounded), findsNothing);
    expect(find.byType(BottomSheet), findsOneWidget);
    expect(find.text('Switch accounts'), findsOneWidget);
    expect(find.text('Buyer account'), findsOneWidget);
    expect(find.text('Creator account'), findsOneWidget);
    final check = tester.widget<Icon>(find.byIcon(Icons.check));
    expect(check.color, Colors.white);
    final checkContainer = tester.widget<Container>(
      find
          .ancestor(
            of: find.byIcon(Icons.check),
            matching: find.byType(Container),
          )
          .first,
    );
    final decoration = checkContainer.decoration! as BoxDecoration;
    expect(decoration.color, maroon);
    expect(decoration.shape, BoxShape.circle);
  });
}
