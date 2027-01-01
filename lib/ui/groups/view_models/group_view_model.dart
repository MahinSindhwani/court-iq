import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../data/repositories/firebase_group_repository.dart';
import '../../../domain/models/group.dart';
import '../../../domain/models/member.dart';
import '../../auth/view_models/auth_state_view_model.dart';
import '../../core/keep_data.dart';

/// One group, live. Restarts after each sign-in.
final groupProvider = StreamProvider.autoDispose.family<Group, String>((
  ref,
  groupId,
) {
  ref.watch(authStateProvider);
  return ref.keepData(ref.watch(groupRepositoryProvider).watchGroup(groupId));
});

/// The players in one group, live.
final membersProvider = StreamProvider.autoDispose.family<List<Member>, String>(
  (ref, groupId) {
    ref.watch(authStateProvider);
    return ref.keepData(
      ref.watch(groupRepositoryProvider).watchMembers(groupId),
    );
  },
);
