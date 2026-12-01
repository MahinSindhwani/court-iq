import 'dart:math';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../data/repositories/firebase_auth_repository.dart';
import '../../../data/repositories/firebase_group_repository.dart';
import '../../../data/repositories/group_repository.dart';
import '../../auth/view_models/auth_state_view_model.dart';

/// A group the user just created, so the screen can show its code.
class NewGroup {
  const NewGroup({required this.id, required this.code});

  final String id;
  final String code;
}

/// Picks invite codes. Tests override it with a seeded `Random`.
final randomProvider = Provider<Random>((ref) => Random.secure());

/// Create and join commands. The state holds the group just created.
class CreateJoinViewModel extends AsyncNotifier<NewGroup?> {
  @override
  Future<NewGroup?> build() async => null;

  Future<void> create(String name) => _run(() async {
    final groups = ref.read(groupRepositoryProvider);
    final uid = _uid();
    final userName = await ref.read(authRepositoryProvider).fetchName(uid);
    final code = await _freeCode(groups);
    final id = await groups.createGroup(
      name: name.trim(),
      code: code,
      uid: uid,
      userName: userName,
    );
    return NewGroup(id: id, code: code);
  });

  /// Returns the joined group's id, or null when joining failed.
  Future<String?> join(String code) async {
    String? groupId;
    await _run(() async {
      final uid = _uid();
      final userName = await ref.read(authRepositoryProvider).fetchName(uid);
      groupId = await ref
          .read(groupRepositoryProvider)
          .joinWithCode(
            code: normalizeCode(code),
            uid: uid,
            userName: userName,
          );
      return null;
    });
    return groupId;
  }

  /// Hides the last error, for example when the form switches modes.
  void clearError() => state = const AsyncData(null);

  // Group screens sit behind AuthGate, so a user is always signed in here.
  String _uid() => ref.read(authStateProvider).value!.uid;

  Future<String> _freeCode(GroupRepository groups) async {
    final random = ref.read(randomProvider);
    for (var attempt = 0; attempt < 5; attempt++) {
      final code = generateCode(random);
      if (!await groups.inviteExists(code)) return code;
    }
    throw const GroupException('Something went wrong. Please try again.');
  }

  Future<void> _run(Future<NewGroup?> Function() command) async {
    state = const AsyncLoading();
    try {
      final result = await command();
      if (!ref.mounted) return;
      state = AsyncData(result);
    } catch (error, stackTrace) {
      if (!ref.mounted) return;
      state = AsyncError(error, stackTrace);
    }
  }
}

final createJoinViewModelProvider =
    AsyncNotifierProvider.autoDispose<CreateJoinViewModel, NewGroup?>(
      CreateJoinViewModel.new,
    );

/// Capital letters without I and O, which look like 1 and 0.
const codeLetters = 'ABCDEFGHJKLMNPQRSTUVWXYZ';

String generateCode(Random random) => String.fromCharCodes([
  for (var i = 0; i < 6; i++)
    codeLetters.codeUnitAt(random.nextInt(codeLetters.length)),
]);

String normalizeCode(String? value) => (value ?? '').trim().toUpperCase();

String? validateCode(String? value) {
  final code = normalizeCode(value);
  final valid = code.length == 6 && code.split('').every(codeLetters.contains);
  return valid ? null : 'Enter the 6-letter code.';
}

String? validateGroupName(String? value) {
  final name = (value ?? '').trim();
  if (name.isEmpty) return 'Enter a group name.';
  if (name.length > 30) return 'Use 30 characters or fewer.';
  return null;
}
