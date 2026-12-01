import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../data/repositories/firebase_auth_repository.dart';

/// Sign up, sign in and sign out commands.
class AuthViewModel extends AsyncNotifier<void> {
  @override
  Future<void> build() async {}

  Future<void> signUp(String name, String email, String password) => _run(
    () => ref
        .read(authRepositoryProvider)
        .signUp(name.trim(), email.trim(), password),
  );

  Future<void> signIn(String email, String password) => _run(
    () => ref.read(authRepositoryProvider).signIn(email.trim(), password),
  );

  Future<void> signOut() =>
      _run(() => ref.read(authRepositoryProvider).signOut());

  /// Hides the last error, for example when the form switches modes.
  void clearError() => state = const AsyncData(null);

  Future<void> _run(Future<void> Function() command) async {
    state = const AsyncLoading();
    try {
      await command();
      if (!ref.mounted) return;
      state = const AsyncData(null);
    } catch (error, stackTrace) {
      if (!ref.mounted) return;
      state = AsyncError(error, stackTrace);
    }
  }
}

final authViewModelProvider = AsyncNotifierProvider<AuthViewModel, void>(
  AuthViewModel.new,
);

String? validateName(String? value) {
  final name = (value ?? '').trim();
  if (name.isEmpty) return 'Enter your name.';
  if (name.length > 30) return 'Use 30 characters or fewer.';
  return null;
}

String? validateEmail(String? value) =>
    (value ?? '').trim().contains('@') ? null : 'Enter a valid email.';

String? validatePassword(String? value) =>
    (value ?? '').length >= 6 ? null : 'Use at least 6 characters.';
