import 'dart:async';

import '../../domain/models/app_user.dart';

/// A short sign-in error for the user.
class AuthException implements Exception {
  const AuthException(this.message);

  final String message;

  @override
  String toString() => message;
}

abstract class AuthRepository {
  /// The signed-in user, or null when nobody is signed in.
  Stream<AppUser?> authStateChanges();

  /// Creates the account and saves the name to `users/{uid}`.
  Future<void> signUp(String name, String email, String password);

  Future<void> signIn(String email, String password);

  Future<void> signOut();

  /// The user's saved name, or "Unknown" when it is missing.
  Future<String> fetchName(String uid);

  /// Saves a new name to `users/{uid}`. Each group's copy is changed
  /// separately, through the group repository.
  Future<void> updateName(String uid, String name);
}

class FakeAuthRepository implements AuthRepository {
  final passwords = <String, String>{};
  final names = <String, String>{};
  final _user = StreamController<AppUser?>.broadcast();

  @override
  Stream<AppUser?> authStateChanges() => _user.stream;

  @override
  Future<void> signUp(String name, String email, String password) async {
    if (passwords.containsKey(email)) {
      throw const AuthException('There is already an account with this email.');
    }
    passwords[email] = password;
    names[email] = name;
    _user.add(AppUser(uid: email, email: email));
  }

  @override
  Future<void> signIn(String email, String password) async {
    if (passwords[email] != password) {
      throw const AuthException('Wrong email or password.');
    }
    _user.add(AppUser(uid: email, email: email));
  }

  @override
  Future<void> signOut() async => _user.add(null);

  @override
  Future<String> fetchName(String uid) async => names[uid] ?? 'Unknown';

  @override
  Future<void> updateName(String uid, String name) async => names[uid] = name;
}
