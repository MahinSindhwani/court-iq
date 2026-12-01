import 'package:courtiq/data/repositories/auth_repository.dart';
import 'package:courtiq/data/repositories/firebase_auth_repository.dart';
import 'package:courtiq/ui/auth/view_models/auth_view_model.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('AuthViewModel', () {
    late FakeAuthRepository repository;
    late ProviderContainer container;

    setUp(() {
      repository = FakeAuthRepository()..passwords['mahin@mun.ca'] = 'secret1';
      container = ProviderContainer(
        overrides: [authRepositoryProvider.overrideWithValue(repository)],
      );
      addTearDown(container.dispose);
    });

    AuthViewModel viewModel() => container.read(authViewModelProvider.notifier);

    test('a wrong password shows the short message', () async {
      await viewModel().signIn('mahin@mun.ca', 'wrong12');

      final state = container.read(authViewModelProvider);
      expect(state.error.toString(), 'Wrong email or password.');
    });

    test('sign-up with a used email shows the short message', () async {
      await viewModel().signUp('Priya', 'mahin@mun.ca', 'secret2');

      final state = container.read(authViewModelProvider);
      expect(
        state.error.toString(),
        'There is already an account with this email.',
      );
    });

    test('sign-up saves the trimmed name', () async {
      await viewModel().signUp('  Priya Rao ', 'priya@mun.ca', 'secret2');

      expect(container.read(authViewModelProvider).hasError, isFalse);
      expect(repository.names['priya@mun.ca'], 'Priya Rao');
    });
  });

  test('validateName rejects empty and 31+ characters', () {
    expect(validateName('   '), isNotNull);
    expect(validateName('a' * 31), isNotNull);
    expect(validateName('a' * 30), isNull);
    expect(validateName(' Mahin '), isNull);
  });
}
