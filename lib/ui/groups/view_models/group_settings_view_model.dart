import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../data/repositories/firebase_group_repository.dart';
import '../../../domain/models/group.dart';
import '../../../domain/models/member.dart';
import '../../auth/view_models/auth_state_view_model.dart';
import 'group_view_model.dart';

class SettingsPlayer {
  const SettingsPlayer({
    required this.uid,
    required this.name,
    required this.isAdmin,
    required this.isMe,
  });

  final String uid;
  final String name;
  final bool isAdmin;
  final bool isMe;
}

/// Everything the Members and settings screen shows, ready to display.
class GroupSettings {
  const GroupSettings({
    required this.name,
    required this.code,
    required this.isAdmin,
    required this.players,
    required this.leaveNote,
    required this.leaveQuestion,
  });

  final String name;
  final String code;
  final bool isAdmin;
  final List<SettingsPlayer> players;

  /// Shown under Leave group only when leaving does more than remove you.
  final String? leaveNote;

  /// The message in the dialog that confirms leaving.
  final String leaveQuestion;
}

final groupSettingsProvider = FutureProvider.autoDispose
    .family<GroupSettings, String>((ref, groupId) async {
      final group = await ref.watch(groupProvider(groupId).future);
      final members = await ref.watch(membersProvider(groupId).future);
      final uid = ref.watch(authStateProvider).value?.uid ?? '';
      return GroupSettings(
        name: group.name,
        code: group.inviteCode,
        isAdmin: group.adminId == uid,
        players: [
          for (final member in byJoinDate(members))
            SettingsPlayer(
              uid: member.uid,
              name: member.name,
              isAdmin: member.uid == group.adminId,
              isMe: member.uid == uid,
            ),
        ],
        leaveNote: leaveNote(group, members, uid),
        leaveQuestion:
            leaveNote(group, members, uid) ??
            'You can join again with the invite code.',
      );
    });

/// Remove, make admin, leave and delete commands for one group.
class GroupSettingsViewModel extends AsyncNotifier<void> {
  GroupSettingsViewModel(this.groupId);

  final String groupId;

  @override
  Future<void> build() async {}

  Future<void> remove(String uid) =>
      _run(() => ref.read(groupRepositoryProvider).removeMember(groupId, uid));

  Future<void> makeAdmin(String uid) =>
      _run(() => ref.read(groupRepositoryProvider).handOffAdmin(groupId, uid));

  /// The admin's role goes to the member who joined next; the last player
  /// leaving deletes the group. Returns whether it worked.
  Future<bool> leave() => _run(() async {
    final repository = ref.read(groupRepositoryProvider);
    // The settings screen watches both, so they are loaded here.
    final group = ref.read(groupProvider(groupId)).value!;
    final members = ref.read(membersProvider(groupId)).value!;
    final uid = ref.read(authStateProvider).value!.uid;
    if (group.adminId != uid) {
      return repository.leaveGroup(groupId, uid);
    }
    final next = nextAdmin(members, uid);
    if (next == null) return repository.deleteGroup(groupId);
    return repository.leaveGroup(groupId, uid, newAdminId: next.uid);
  });

  Future<bool> deleteGroup() =>
      _run(() => ref.read(groupRepositoryProvider).deleteGroup(groupId));

  Future<bool> _run(Future<void> Function() command) async {
    state = const AsyncLoading();
    try {
      await command();
      if (!ref.mounted) return true;
      state = const AsyncData(null);
      return true;
    } catch (error, stackTrace) {
      if (!ref.mounted) return false;
      state = AsyncError(error, stackTrace);
      return false;
    }
  }
}

final groupSettingsViewModelProvider = AsyncNotifierProvider.autoDispose
    .family<GroupSettingsViewModel, void, String>(GroupSettingsViewModel.new);

/// Oldest member first; the same join time falls back to the uid so the
/// order never changes between devices.
List<Member> byJoinDate(List<Member> members) => [...members]
  ..sort((a, b) {
    final byTime = a.joinedAt.compareTo(b.joinedAt);
    return byTime != 0 ? byTime : a.uid.compareTo(b.uid);
  });

/// Who becomes admin when [leavingUid] leaves, or null when nobody is left.
Member? nextAdmin(List<Member> members, String leavingUid) =>
    byJoinDate(members).where((m) => m.uid != leavingUid).firstOrNull;

String? leaveNote(Group group, List<Member> members, String uid) {
  if (group.adminId != uid) return null;
  final next = nextAdmin(members, uid);
  if (next == null) {
    return "You're the only player, so leaving deletes the group.";
  }
  return '${next.name} becomes admin when you leave.';
}
