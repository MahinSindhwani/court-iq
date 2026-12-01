import 'package:courtiq/data/repositories/firebase_group_repository.dart';
import 'package:courtiq/data/repositories/group_repository.dart';
import 'package:courtiq/domain/models/app_user.dart';
import 'package:courtiq/domain/models/group.dart';
import 'package:courtiq/domain/models/member.dart';
import 'package:courtiq/ui/auth/view_models/auth_state_view_model.dart';
import 'package:courtiq/ui/groups/view_models/group_settings_view_model.dart';
import 'package:courtiq/ui/groups/view_models/group_view_model.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

Member _member(String uid, int day) => Member(
  uid: uid,
  groupId: 'g1',
  name: uid,
  groupName: 'Smashers',
  joinedAt: DateTime(2026, 11, day),
);

void main() {
  group('GroupSettingsViewModel.leave', () {
    late FakeGroupRepository repository;

    // Signs in as the admin, alice, with the given players in g1.
    Future<ProviderContainer> signedInAsAdmin(List<Member> members) async {
      repository = FakeGroupRepository()
        ..groups['g1'] = Group(
          id: 'g1',
          name: 'Smashers',
          adminId: 'alice',
          inviteCode: 'ABCDEF',
          createdAt: DateTime(2026, 11),
        )
        ..members['g1'] = members;
      final container = ProviderContainer(
        overrides: [
          groupRepositoryProvider.overrideWithValue(repository),
          authStateProvider.overrideWith(
            (ref) => Stream.value(const AppUser(uid: 'alice', email: 'a@b.ca')),
          ),
        ],
      );
      addTearDown(container.dispose);
      // The screen keeps these loaded; the test does the same.
      container.listen(authStateProvider, (_, _) {});
      container.listen(groupProvider('g1'), (_, _) {});
      container.listen(membersProvider('g1'), (_, _) {});
      container.listen(groupSettingsViewModelProvider('g1'), (_, _) {});
      await container.read(authStateProvider.future);
      await container.read(groupProvider('g1').future);
      await container.read(membersProvider('g1').future);
      return container;
    }

    test('the admin leaving hands the role to the earliest joiner', () async {
      final container = await signedInAsAdmin([
        _member('alice', 1),
        _member('dev', 9),
        _member('priya', 3),
      ]);

      final left = await container
          .read(groupSettingsViewModelProvider('g1').notifier)
          .leave();

      expect(left, isTrue);
      expect(repository.groups['g1']!.adminId, 'priya');
      expect(
        repository.members['g1']!.map((m) => m.uid),
        isNot(contains('alice')),
      );
    });

    test('the last player leaving deletes the group', () async {
      final container = await signedInAsAdmin([_member('alice', 1)]);

      await container
          .read(groupSettingsViewModelProvider('g1').notifier)
          .leave();

      expect(repository.groups, isNot(contains('g1')));
    });
  });
}
