import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../auth/view_models/auth_state_view_model.dart';
import '../../core/error_message.dart';
import '../../core/group_nav_bar.dart';
import '../../core/group_title.dart';
import '../../core/loading.dart';
import '../../core/match_scoreboard.dart';
import '../../core/theme.dart';
import '../../groups/view_models/group_view_model.dart';
import '../../ranks/widgets/rating_mode_switch.dart';
import '../view_models/profile_view_model.dart';

/// Every match of one player in one mode, by day. Without [uid] they are
/// yours.
class RecentMatchesScreen extends ConsumerWidget {
  const RecentMatchesScreen({super.key, required this.groupId, this.uid});

  final String groupId;
  final String? uid;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final groupName = ref.watch(groupProvider(groupId)).value?.name ?? '';
    final me = ref.watch(authStateProvider).value?.uid ?? '';
    final profileAsync = ref.watch(
      profileProvider((groupId: groupId, uid: uid ?? me)),
    );
    final player = profileAsync.value?.name;
    final from = '${profilePath(groupId, uid)}/matches';
    return Scaffold(
      appBar: AppBar(
        title: GroupTitle(
          title: 'Recent matches',
          groupName: player == null ? groupName : '$player · $groupName',
        ),
      ),
      body: profileAsync.when(
        skipLoadingOnReload: true,
        loading: () => const Loading(),
        error: (error, stackTrace) => Center(child: ErrorMessage(error: error)),
        data: (profile) => ListView(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
          children: [
            const RatingModeSwitch(),
            if (profile.days.isEmpty)
              Padding(
                padding: const EdgeInsets.all(32),
                child: Text(
                  profile.empty,
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ),
            for (final day in profile.days) ...[
              const SizedBox(height: 16),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 4),
                child: Text(
                  day.label.toUpperCase(),
                  style: Theme.of(context).textTheme.labelSmall,
                ),
              ),
              const SizedBox(height: 8),
              Card(
                margin: EdgeInsets.zero,
                clipBehavior: Clip.antiAlias,
                child: Column(
                  children: [
                    for (final (index, match) in day.matches.indexed) ...[
                      if (index > 0)
                        const Divider(
                          height: 1,
                          indent: 16,
                          color: AppColors.divider,
                        ),
                      MatchScoreboard(
                        top: match.top,
                        bottom: match.bottom,
                        topScores: match.topScores,
                        bottomScores: match.bottomScores,
                        topWon: match.topWon,
                        bottomWon: match.bottomWon,
                        change: match.change,
                        onTap: () => context.go('$from/${match.id}'),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ],
        ),
      ),
      bottomNavigationBar: GroupNavBar(
        groupId: groupId,
        current: uid == null ? GroupTab.profile : GroupTab.leaderboard,
      ),
    );
  }
}
