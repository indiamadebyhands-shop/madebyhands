import 'package:fpdart/fpdart.dart';
import 'package:madebyhands/core/error/failures.dart';
import 'package:madebyhands/features/auth/domain/entities/user_entity.dart';

/// Returned by [AuthRepository.getCurrentUser] when nobody is signed in, so
/// callers can tell "signed out" apart from a real error.
class SignedOutFailure extends Failure {
  SignedOutFailure() : super('You are signed out.');
}

/// Returned by [AuthRepository.signInWithGoogle] when the person closed the
/// Google window or backed out. It is not an error, so nothing is shown.
class SignInCancelledFailure extends Failure {
  SignInCancelledFailure() : super('Google sign-in was cancelled.');
}

abstract interface class AuthRepository {
  Future<Either<Failure, UserEntity>> signInWithGoogle();
  Future<Either<Failure, UserEntity>> signUpWithRole({
    required String uid,
    required String email,
    required String name,
    required String phone,
    required String role,
  });
  Future<Either<Failure, UserEntity>> getCurrentUser();
  Future<Either<Failure, UserEntity>> updateProfile({
    required String uid,
    required String name,
    required String phone,
  });
  Future<Either<Failure, void>> deleteAccount(String uid, String reason);

  /// Pauses the account until the person signs in again.
  Future<Either<Failure, void>> deactivateAccount(String uid);
  Future<Either<Failure, void>> signOut();
}
