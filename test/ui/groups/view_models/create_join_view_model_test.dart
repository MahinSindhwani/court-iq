import 'dart:math';

import 'package:courtiq/data/repositories/auth_repository.dart';
import 'package:courtiq/data/repositories/firebase_auth_repository.dart';
import 'package:courtiq/data/repositories/firebase_group_repository.dart';
import 'package:courtiq/data/repositories/group_repository.dart';
import 'package:courtiq/domain/models/app_user.dart';
import 'package:courtiq/ui/auth/view_models/auth_state_view_model.dart';
import 'package:courtiq/ui/groups/view_models/create_join_view_model.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('CreateJoinViewModel', () {
    late ProviderContainer container;

    setUp(() async {
      container = ProviderContainer(
        overrides: [
          authRepositoryProvider.overrideWithValue(FakeAuthRepository()),
          groupRepositoryProvider.overrideWithValue(FakeGroupRepository()),
          authStateProvider.overrideWith(
            (ref) => Stream.value(const AppUser(uid: 'u1', email: 'a@b.ca')),
          ),
        ],
      );
      addTearDown(container.dispose);
      // Keeps both providers alive between reads, with the user loaded.
      container.listen(authStateProvider, (_, _) {});
      container.listen(createJoinViewModelProvider, (_, _) {});
      await container.read(authStateProvider.future);
    });

    test('a missing code shows the short message', () async {
      final groupId = await container
          .read(createJoinViewModelProvider.notifier)
          .join('ABCDEF');

      expect(groupId, isNull);
      expect(
        container.read(createJoinViewModelProvider).error.toString(),
        'Code not found. Check it and try again.',
      );
    });
  });

  test('generateCode uses 6 letters without I and O', () {
    final random = Random(1);
    for (var i = 0; i < 200; i++) {
      final code = generateCode(random);
      expect(code, matches(RegExp(r'^[A-HJ-NP-Z]{6}$')));
    }
  });
}
