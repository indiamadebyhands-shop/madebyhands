import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:madebyhands/core/constants/feature_flags.dart';
import 'package:madebyhands/core/error/failures.dart';
import 'package:madebyhands/core/theme/app_theme.dart';
import 'package:madebyhands/features/auth/domain/entities/user_entity.dart';
import 'package:madebyhands/features/auth/domain/repositories/auth_repository.dart';
import 'package:madebyhands/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:madebyhands/features/auth/presentation/pages/welcome_screen.dart';

class _RecordingAuthRepository implements AuthRepository {
  int googleSignInCalls = 0;

  @override
  Future<Either<Failure, UserEntity>> getCurrentUser() async =>
      left(SignedOutFailure());

  @override
  Future<Either<Failure, UserEntity>> signInWithGoogle() async {
    googleSignInCalls += 1;
    return left(Failure('Test sign-in stopped.'));
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  Widget landing(_RecordingAuthRepository repository) => BlocProvider(
    create: (_) =>
        AuthBloc(authRepository: repository)..add(AuthIsUserLoggedIn()),
    child: MaterialApp(
      theme: AppTheme.lightThemeMode,
      home: const WelcomeScreen(),
    ),
  );

  testWidgets('landing matches the crafted-with-soul experience', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1200, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(landing(_RecordingAuthRepository()));
    await tester.pumpAndSettle();

    expect(find.bySemanticsLabel('Crafted with Soul.'), findsOneWidget);
    expect(find.text('Every craft has a home.'), findsOneWidget);
    expect(find.text('Paintings & Fine Art'), findsOneWidget);
    expect(find.text('Pottery & Ceramics'), findsOneWidget);
    expect(
      find.text('Sign in with Google'),
      kGoogleSignInEnabled ? findsOneWidget : findsNothing,
    );
    expect(find.text('Terms and Conditions'), findsOneWidget);
    expect(find.text('Privacy Policy'), findsOneWidget);
  });

  testWidgets('category cards use the same Google sign-in flow as the CTA', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1200, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final repository = _RecordingAuthRepository();

    await tester.pumpWidget(landing(repository));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Paintings & Fine Art'));
    await tester.pumpAndSettle();
    expect(repository.googleSignInCalls, kGoogleSignInEnabled ? 1 : 0);

    if (kGoogleSignInEnabled) {
      await tester.tap(find.text('Sign in with Google'));
      await tester.pumpAndSettle();
      expect(repository.googleSignInCalls, 2);
    }

    expect(find.text('Test sign-in stopped.'), findsNothing);
  });

  testWidgets('landing stays usable on a phone-sized screen', (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(landing(_RecordingAuthRepository()));
    await tester.pumpAndSettle();

    expect(find.bySemanticsLabel('Crafted with Soul.'), findsOneWidget);
    expect(find.text('Paintings & Fine Art'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('landing does not overflow on a narrow phone', (tester) async {
    tester.view.physicalSize = const Size(320, 568);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(landing(_RecordingAuthRepository()));
    await tester.pumpAndSettle();

    expect(find.bySemanticsLabel('Crafted with Soul.'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
