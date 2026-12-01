import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// A Firebase Authentication error code, without Firebase types.
class AuthServiceException implements Exception {
  const AuthServiceException(this.code);

  final String code;
}

class AuthService {
  final _auth = FirebaseAuth.instance;

  /// The signed-in user's uid and email, or null when signed out.
  Stream<({String uid, String email})?> userChanges() =>
      _auth.authStateChanges().map(
        (user) =>
            user == null ? null : (uid: user.uid, email: user.email ?? ''),
      );

  /// Creates the account, signs it in and returns its uid.
  Future<String> createAccount(String email, String password) =>
      _guard(() async {
        final credential = await _auth.createUserWithEmailAndPassword(
          email: email,
          password: password,
        );
        return credential.user!.uid;
      });

  Future<void> signIn(String email, String password) => _guard(
    () => _auth.signInWithEmailAndPassword(email: email, password: password),
  );

  Future<void> signOut() => _auth.signOut();

  Future<T> _guard<T>(Future<T> Function() call) async {
    try {
      return await call();
    } on FirebaseAuthException catch (error) {
      throw AuthServiceException(error.code);
    }
  }
}

final authServiceProvider = Provider<AuthService>((ref) => AuthService());
