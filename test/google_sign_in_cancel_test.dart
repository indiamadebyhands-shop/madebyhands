import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:madebyhands/core/error/failures.dart';
import 'package:madebyhands/features/auth/data/datasources/auth_remote_data_source.dart';
import 'package:madebyhands/features/auth/domain/entities/user_entity.dart';
import 'package:madebyhands/features/auth/domain/repositories/auth_repository.dart';
import 'package:madebyhands/features/auth/presentation/bloc/auth_bloc.dart';

class _CancellingRepository implements AuthRepository {
  final Failure failure;
  _CancellingRepository(this.failure);

  @override
  Future<Either<Failure, UserEntity>> signInWithGoogle() async => left(failure);

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  test('closing the Google window is recognised as a dismissal', () {
    expect(isGoogleSignInDismissed(PlatformException(code: 'popup_closed')), isTrue);
    expect(
      isGoogleSignInDismissed(PlatformException(code: 'popup_closed_by_user')),
      isTrue,
    );
    expect(
      isGoogleSignInDismissed(PlatformException(code: 'sign_in_canceled')),
      isTrue,
    );
    expect(isGoogleSignInDismissed(Exception('popup_closed')), isTrue);
    expect(
      isGoogleSignInDismissed(PlatformException(code: 'network_error')),
      isFalse,
    );
    expect(isGoogleSignInDismissed(Exception('Something else')), isFalse);
  });

  test('a dismissed sign-in returns to the welcome screen with no error', () async {
    final bloc = AuthBloc(
      authRepository: _CancellingRepository(SignInCancelledFailure()),
    );
    final states = <Type>[];
    final subscription = bloc.stream.listen((s) => states.add(s.runtimeType));
    bloc.add(AuthGoogleSignInRequested());
    await Future<void>.delayed(const Duration(milliseconds: 50));
    expect(states, [AuthLoading, AuthInitial]);
    await subscription.cancel();
    await bloc.close();
  });

  test('a real sign-in failure still shows its message', () async {
    final bloc = AuthBloc(
      authRepository: _CancellingRepository(Failure('Network unavailable.')),
    );
    final states = <AuthState>[];
    final subscription = bloc.stream.listen(states.add);
    bloc.add(AuthGoogleSignInRequested());
    await Future<void>.delayed(const Duration(milliseconds: 50));
    expect(states.last, isA<AuthFailure>());
    await subscription.cancel();
    await bloc.close();
  });
}
