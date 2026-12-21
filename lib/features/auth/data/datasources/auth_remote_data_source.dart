import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart' show PlatformException;
import 'package:google_sign_in/google_sign_in.dart';
import 'package:madebyhands/core/services/notification_messaging_service.dart';
import 'package:madebyhands/features/auth/data/models/user_model.dart';
import 'package:madebyhands/features/auth/domain/entities/user_entity.dart';

/// True when [error] only means the person closed the Google window or backed
/// out (web "popup closed", Android "sign in cancelled").
@visibleForTesting
bool isGoogleSignInDismissed(Object error) {
  const dismissedCodes = {
    'popup_closed',
    'popup_closed_by_user',
    'sign_in_canceled',
    'sign_in_cancelled',
    'canceled',
    'cancelled',
  };
  if (error is PlatformException) {
    return dismissedCodes.contains(error.code.toLowerCase()) ||
        (error.message ?? '').toLowerCase().contains('popup_closed');
  }
  return error.toString().toLowerCase().contains('popup_closed');
}

abstract interface class AuthRemoteDataSource {
  Future<UserModel?> signInWithGoogle();
  Future<UserModel> signUpWithRole({
    required String uid,
    required String email,
    required String name,
    required String phone,
    required String role,
  });

  /// The signed-in user's profile, or null when nobody is signed in.
  Future<UserModel?> getCurrentUserData();
  Future<UserModel> updateProfile({
    required String uid,
    required String name,
    required String phone,
  });
  Future<void> deleteAccount(String uid, String reason);
  Future<void> signOut();
}

class AuthRemoteDataSourceImpl implements AuthRemoteDataSource {
  final FirebaseAuth firebaseAuth;
  final FirebaseFirestore firestore;
  final GoogleSignIn googleSignIn;
  final FirebaseStorage storage;

  AuthRemoteDataSourceImpl({
    required this.firebaseAuth,
    required this.firestore,
    required this.googleSignIn,
    required this.storage,
  });

  UserModel _userFromDocument(DocumentSnapshot<Map<String, dynamic>> doc) {
    final data = doc.data() ?? const <String, dynamic>{};
    final storedUid = data['uid'] as String?;
    return UserModel.fromJson({
      ...data,
      'uid': storedUid == null || storedUid.isEmpty ? doc.id : storedUid,
    });
  }

  @override
  Future<UserModel?> signInWithGoogle() async {
    try {
      final googleUser = await googleSignIn.signIn();
      if (googleUser == null) return null;

      final googleAuth = await googleUser.authentication;
      if (googleAuth.idToken == null && googleAuth.accessToken == null) {
        throw Exception(
          'Google did not return sign-in credentials. Please try again.',
        );
      }

      final credential = GoogleAuthProvider.credential(
        accessToken: googleAuth.accessToken,
        idToken: googleAuth.idToken,
      );
      final userCredential = await firebaseAuth.signInWithCredential(
        credential,
      );
      final user = userCredential.user;
      if (user == null) return null;

      final email = user.email ?? '';
      final userDoc = await firestore.collection('users').doc(user.uid).get();
      if (userDoc.exists && userDoc.data() != null) {
        return _userFromDocument(userDoc);
      }
      if (UserEntity.presetSuperAdminEmails.contains(email.toLowerCase())) {
        // Preset administrators get their profile created on first sign-in.
        return await signUpWithRole(
          uid: user.uid,
          email: email,
          name: user.displayName ?? 'Admin',
          phone: '',
          role: 'admin',
        );
      }
      // An empty role sends the user to role selection.
      return UserModel(
        uid: user.uid,
        email: email,
        name: user.displayName ?? '',
        role: '',
      );
    } on FirebaseAuthException catch (e) {
      if (e.code == 'popup-closed-by-user' ||
          e.code == 'cancelled-popup-request' ||
          e.code == 'web-context-canceled') {
        return null;
      }
      throw Exception(e.message ?? 'Google sign-in failed. Please try again.');
    } catch (e) {
      if (isGoogleSignInDismissed(e)) return null;
      debugPrint('Google sign-in error: $e');
      rethrow;
    }
  }

  @override
  Future<UserModel> signUpWithRole({
    required String uid,
    required String email,
    required String name,
    required String phone,
    required String role,
  }) async {
    final normalizedRole = role.toLowerCase().trim() == 'seller'
        ? 'creator'
        : role.toLowerCase().trim();
    if (normalizedRole != 'buyer' &&
        normalizedRole != 'creator' &&
        normalizedRole != 'admin') {
      throw ArgumentError('Unsupported account role.');
    }
    final reference = firestore.collection('users').doc(uid);
    return firestore.runTransaction((transaction) async {
      final existing = await transaction.get(reference);
      if (existing.exists && existing.data() != null) {
        final current = _userFromDocument(existing);
        if (current.isAdminOrManager) {
          throw StateError(
            'Administrator accounts cannot switch marketplace roles.',
          );
        }
        final updatedRoles = <String>{...current.roles, normalizedRole}.toList();
        transaction.update(reference, {
          'name': name,
          'email': email,
          'phone': phone,
          'role': normalizedRole,
          'roles': updatedRoles,
          'updatedAt': FieldValue.serverTimestamp(),
        });
        return current.copyWith(
          name: name,
          email: email,
          phone: phone,
          role: normalizedRole,
          roles: updatedRoles,
        );
      }
      final userModel = UserModel(
        uid: uid,
        email: email,
        name: name,
        phone: phone,
        role: normalizedRole,
        roles: normalizedRole == 'admin' ? const [] : [normalizedRole],
      );
      transaction.set(reference, userModel.toJson());
      return userModel;
    });
  }

  @override
  Future<UserModel?> getCurrentUserData() async {
    // On web the persisted session is restored asynchronously, so
    // currentUser can be null for a moment after start-up.
    final user =
        firebaseAuth.currentUser ??
        await firebaseAuth
            .authStateChanges()
            .first
            .timeout(const Duration(seconds: 10), onTimeout: () => null);
    if (user == null) return null;

    final userDoc = await firestore.collection('users').doc(user.uid).get();
    if (userDoc.exists && userDoc.data() != null) {
      return _userFromDocument(userDoc);
    }
    // Signed in with Firebase but no profile yet: ask for a role.
    return UserModel(
      uid: user.uid,
      email: user.email ?? '',
      name: user.displayName ?? '',
      role: '',
    );
  }

  @override
  Future<UserModel> updateProfile({
    required String uid,
    required String name,
    required String phone,
  }) async {
    final reference = firestore.collection('users').doc(uid);
    await reference.update({'name': name.trim(), 'phone': phone.trim()});
    if (firebaseAuth.currentUser?.uid == uid) {
      await firebaseAuth.currentUser?.updateDisplayName(name.trim());
    }
    final snapshot = await reference.get();
    if (!snapshot.exists || snapshot.data() == null) {
      throw StateError('User profile not found.');
    }
    return _userFromDocument(snapshot);
  }

  @override
  Future<void> deleteAccount(String uid, String reason) async {
    final currentUser = firebaseAuth.currentUser;
    if (currentUser == null || currentUser.uid != uid) {
      throw Exception('Please sign in again before deleting your account.');
    }
    // Firebase only deletes accounts that signed in recently. Checking first
    // avoids wiping the user's data and then failing to delete the login.
    final lastSignIn = currentUser.metadata.lastSignInTime;
    if (lastSignIn == null ||
        DateTime.now().difference(lastSignIn) > const Duration(minutes: 4)) {
      throw Exception(
        'For your security, sign out and sign in again, then delete your account.',
      );
    }

    final userDoc = await firestore.collection('users').doc(uid).get();
    final userData = userDoc.data() ?? const <String, dynamic>{};
    final role = (userData['role'] as String? ?? '').toLowerCase();
    final roles = (userData['roles'] as List<dynamic>? ?? const [])
        .whereType<String>()
        .map((value) => value.toLowerCase().trim())
        .toSet();

    // Record why they left before wiping their data. This is a one-way,
    // write-only log for the platform's own records; the account itself is
    // still deleted immediately rather than waiting on any review.
    try {
      await firestore.collection('account_deletions').add({
        'uid': uid,
        'email': userDoc.data()?['email'] ?? currentUser.email ?? '',
        'role': role,
        'roles': roles.toList(),
        'reason': reason.trim(),
        'deletedAt': FieldValue.serverTimestamp(),
      });
    } catch (error) {
      debugPrint('Could not record account-deletion reason: $error');
    }

    if (role == 'creator' || role == 'seller' || roles.contains('creator')) {
      await _deleteQuietly(firestore.collection('creator_profiles').doc(uid));
      await _deleteQuietly(firestore.collection('creator_verifications').doc(uid));
      await _deleteQuietly(firestore.collection('creator_bank_accounts').doc(uid));
      await _deleteQuery(
        firestore.collection('products').where('creatorUid', isEqualTo: uid),
      );
      await _deleteQuery(
        firestore.collection('notifications').where('creatorUid', isEqualTo: uid),
      );
      await _deleteStorageFolder(storage.ref('creator_profiles/$uid'));
      await _deleteStorageFolder(storage.ref('products/$uid'));
    }
    await _deleteQuery(
      firestore.collection('users').doc(uid).collection('favorites'),
    );
    await _deleteQuery(
      firestore.collection('users').doc(uid).collection('addresses'),
    );
    await _deleteQuietly(firestore.collection('cart_snapshots').doc(uid));
    await NotificationMessagingService.instance.unregister();
    await _deleteQuery(
      firestore.collection('users').doc(uid).collection('devices'),
    );
    await firestore.collection('users').doc(uid).delete();

    try {
      await currentUser.delete();
    } on FirebaseAuthException catch (e) {
      if (e.code == 'requires-recent-login') {
        throw Exception(
          'For your security, sign out and sign in again, then delete your account.',
        );
      }
      throw Exception(e.message ?? 'Your account could not be deleted.');
    }
    try {
      await googleSignIn.signOut();
    } catch (_) {}
  }

  Future<void> _deleteQuietly(DocumentReference<Map<String, dynamic>> ref) async {
    try {
      await ref.delete();
    } catch (error) {
      debugPrint('Account cleanup skipped ${ref.path}: $error');
    }
  }

  Future<void> _deleteQuery(Query<Map<String, dynamic>> query) async {
    try {
      final snapshot = await query.get();
      for (final doc in snapshot.docs) {
        await _deleteQuietly(doc.reference);
      }
    } catch (error) {
      debugPrint('Account cleanup query failed: $error');
    }
  }

  Future<void> _deleteStorageFolder(Reference folder) async {
    try {
      final listing = await folder.listAll();
      for (final item in listing.items) {
        try {
          await item.delete();
        } catch (_) {}
      }
      for (final prefix in listing.prefixes) {
        await _deleteStorageFolder(prefix);
      }
    } catch (error) {
      debugPrint('Storage cleanup skipped ${folder.fullPath}: $error');
    }
  }

  @override
  Future<void> signOut() async {
    // Must run while still signed in: it deletes this device's token.
    await NotificationMessagingService.instance.unregister();
    try {
      await googleSignIn.signOut();
    } catch (_) {
      // Google may already be signed out; Firebase sign-out still matters.
    }
    await firebaseAuth.signOut();
  }
}
