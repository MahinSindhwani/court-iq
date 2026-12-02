import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../domain/models/app_user.dart';
import '../services/auth_service.dart';
import '../services/firestore_service.dart';
import 'auth_repository.dart';

class FirebaseAuthRepository implements AuthRepository {
  FirebaseAuthRepository(this._auth, this._firestore);

  final AuthService _auth;
  final FirestoreService _firestore;

  @override
  Stream<AppUser?> authStateChanges() => _auth.userChanges().map(
    (user) => user == null ? null : AppUser(uid: user.uid, email: user.email),
  );

  @override
  Future<void> signUp(String name, String email, String password) async {
    final uid = await _guard(() => _auth.createAccount(email, password));
    try {
      await _firestore.setDocument('users/$uid', {'name': name});
    } catch (_) {
      // The account already exists and is signed in. A missing name shows as
      // "Unknown" until the player edits it on their profile.
    }
  }

  @override
  Future<void> signIn(String email, String password) =>
      _guard(() => _auth.signIn(email, password));

  @override
  Future<void> signOut() => _auth.signOut();

  @override
  Future<String> fetchName(String uid) async {
    final user = await _firestore.getDocument('users/$uid');
    final name = user?['name'];
    return name is String ? name : 'Unknown';
  }

  @override
  Future<void> updateName(String uid, String name) async {
    try {
      await _firestore.setDocument('users/$uid', {'name': name});
    } catch (_) {
      throw const AuthException("Couldn't save your name. Please try again.");
    }
  }

  Future<T> _guard<T>(Future<T> Function() call) async {
    try {
      return await call();
    } on AuthServiceException catch (error) {
      throw AuthException(_message(error.code));
    }
  }

  String _message(String code) => switch (code) {
    'invalid-credential' ||
    'wrong-password' ||
    'user-not-found' => 'Wrong email or password.',
    'email-already-in-use' => 'There is already an account with this email.',
    'invalid-email' => 'Enter a valid email.',
    'weak-password' => 'Use at least 6 characters.',
    'too-many-requests' => 'Too many tries. Wait a minute and try again.',
    'network-request-failed' => 'No connection. Check your internet.',
    _ => 'Something went wrong. Please try again.',
  };
}

final authRepositoryProvider = Provider<AuthRepository>(
  (ref) => FirebaseAuthRepository(
    ref.watch(authServiceProvider),
    ref.watch(firestoreServiceProvider),
  ),
);
