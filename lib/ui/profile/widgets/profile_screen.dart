import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../auth/view_models/auth_state_view_model.dart';
import '../../auth/view_models/auth_view_model.dart';
import '../../core/delta_chip.dart';
import '../../core/error_message.dart';
import '../../core/group_nav_bar.dart';
import '../../core/group_title.dart';
import '../../core/loading.dart';
import '../../core/player_avatar.dart';
import '../../core/rank_badge.dart';
import '../../core/streak_mark.dart';
import '../../core/page.dart';
import '../../core/theme.dart';
import '../../groups/view_models/group_view_model.dart';
import '../view_models/profile_view_model.dart';
import '../../ranks/widgets/rating_mode_switch.dart';
import '../../stakes/view_models/stakes_view_model.dart';
import 'edit_name_dialog.dart';
import 'rating_chart.dart';

/// Without [uid] it is your own profile, from the Profile tab; with one,
/// another player's, opened from the leaderboard.
class ProfileScreen extends ConsumerWidget {
  const ProfileScreen({super.key, required this.groupId, this.uid});

  final String groupId;
  final String? uid;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final groupName = ref.watch(groupProvider(groupId)).value?.name ?? '';
    final me = ref.watch(authStateProvider).value?.uid ?? '';
    final profileAsync = ref.watch(
      profileProvider((groupId: groupId, uid: uid ?? me)),
    );
    // Another player's profile names them, so it is not mistaken for yours.
    final player = uid == null ? null : profileAsync.value?.name;
    return Scaffold(
      appBar: PageBar(
        title: GroupTitle(
          title: player == null ? 'Profile' : 'Profile ($player)',
          groupName: groupName,
        ),
      ),
      body: profileAsync.when(
        // Switching Singles and Doubles keeps the old profile until the new
        // one is ready.
        skipLoadingOnReload: true,
        loading: () => const Loading(),
        error: (error, stackTrace) => Center(child: ErrorMessage(error: error)),
        data: (profile) => _Profile(
          groupId: groupId,
          onProfileTab: uid == null,
          // Where this profile lives, so a match opened from it returns here.
          from: profilePath(groupId, uid),
          profile: profile,
        ),
      ),
      bottomNavigationBar: GroupNavBar(
        groupId: groupId,
        current: uid == null ? GroupTab.profile : GroupTab.leaderboard,
      ),
    );
  }
}

class _Profile extends ConsumerWidget {
  const _Profile({
    required this.groupId,
    required this.onProfileTab,
    required this.from,
    required this.profile,
  });

  final String groupId;
  final bool onProfileTab;
  final String from;
  final ProfileView profile;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return ListView(
      padding: pagePadding(context),
      children: [
        _Header(profile: profile),
        const SizedBox(height: 16),
        const RatingModeSwitch(),
        const SizedBox(height: 12),
        _RatingCard(profile: profile),
        const SizedBox(height: 12),
        _Record(profile: profile),
        const SizedBox(height: 12),
        Card(
          margin: EdgeInsets.zero,
          clipBehavior: Clip.antiAlias,
          child: Column(
            children: [
              _Link(
                icon: Icons.history,
                label: 'Recent matches',
                trailing: profile.matchCount,
                onTap: () => context.go('$from/matches'),
              ),
              const Divider(height: 1, indent: 52),
              _Link(
                icon: Icons.people_outline,
                label: 'Head-to-head',
                onTap: () => context.go('$from/head-to-head'),
              ),
              // Stakes are private, so only your own Profile tab shows them,
              // not your row opened from the leaderboard.
              if (onProfileTab) ...[
                const Divider(height: 1, indent: 52),
                _Link(
                  icon: Icons.redeem,
                  label: 'Stakes',
                  trailing: ref
                      .watch(stakesViewProvider(groupId))
                      .value
                      ?.summary,
                  onTap: () => context.go('$from/stakes'),
                ),
              ],
            ],
          ),
        ),
        if (profile.isMe) ...[
          const SizedBox(height: 16),
          Center(
            child: TextButton(
              style: TextButton.styleFrom(foregroundColor: AppColors.coralText),
              onPressed: () =>
                  ref.read(authViewModelProvider.notifier).signOut(),
              child: const Text('Sign out'),
            ),
          ),
        ],
      ],
    );
  }
}

class _Header extends StatelessWidget {
  const _Header({required this.profile});

  final ProfileView profile;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Row(
      children: [
        PlayerAvatar(name: profile.name, size: 60),
        const SizedBox(width: 14),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Flexible(
                    child: Text(
                      profile.name,
                      style: text.titleLarge,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  if (profile.isMe)
                    IconButton(
                      icon: const Icon(Icons.edit_outlined, size: 18),
                      tooltip: 'Edit name',
                      color: AppColors.textSecondary,
                      onPressed: () => showDialog<void>(
                        context: context,
                        builder: (_) => EditNameDialog(name: profile.name),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 4),
              Wrap(
                spacing: 8,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  if (profile.rank != null) RankBadge(rank: profile.rank!),
                  if (profile.streak != null)
                    StreakMark(text: profile.streak!, chip: true),
                  if (profile.status != null)
                    Text(profile.status!, style: text.bodySmall),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _RatingCard extends StatelessWidget {
  const _RatingCard({required this.profile});

  final ProfileView profile;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(profile.ratingTitle, style: text.bodySmall),
            const SizedBox(height: 6),
            Wrap(
              spacing: 10,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Text(
                  profile.rating,
                  style: const TextStyle(
                    fontSize: 40,
                    fontWeight: FontWeight.w800,
                    height: 1,
                    fontFeatures: tabularFigures,
                  ),
                ),
                if (profile.change != null) ...[
                  DeltaChip(change: profile.change!),
                  Text('since last session', style: text.bodySmall),
                ],
              ],
            ),
            const SizedBox(height: 12),
            if (profile.points.isEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 24),
                child: Center(
                  child: Text('No matches yet.', style: text.bodySmall),
                ),
              )
            else ...[
              RatingChart(profile: profile),
              const SizedBox(height: 6),
              SizedBox(
                width: double.infinity,
                child: Wrap(
                  alignment: WrapAlignment.spaceBetween,
                  spacing: 8,
                  children: [
                    Text('Start', style: text.bodySmall),
                    Text(
                      'Match ${profile.points.last.match}',
                      style: text.bodySmall,
                    ),
                  ],
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _Record extends StatelessWidget {
  const _Record({required this.profile});

  final ProfileView profile;

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: EdgeInsets.zero,
      child: IntrinsicHeight(
        child: Row(
          children: [
            _Stat(value: profile.wins, label: 'Wins', color: AppColors.green),
            const VerticalDivider(width: 1, indent: 12, endIndent: 12),
            _Stat(value: profile.draws, label: 'Draws', color: AppColors.text),
            const VerticalDivider(width: 1, indent: 12, endIndent: 12),
            _Stat(
              value: profile.losses,
              label: 'Losses',
              color: AppColors.coralText,
            ),
          ],
        ),
      ),
    );
  }
}

class _Stat extends StatelessWidget {
  const _Stat({required this.value, required this.label, required this.color});

  final String value;
  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 12),
        child: Column(
          children: [
            Text(
              value,
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.w800,
                color: color,
                fontFeatures: tabularFigures,
              ),
            ),
            Text(label, style: Theme.of(context).textTheme.bodySmall),
          ],
        ),
      ),
    );
  }
}

class _Link extends StatelessWidget {
  const _Link({
    required this.icon,
    required this.label,
    this.trailing,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final String? trailing;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return ListTile(
      leading: Icon(icon, color: AppColors.green),
      minLeadingWidth: 20,
      // Large text moves the summary under the label.
      title: Wrap(
        alignment: WrapAlignment.spaceBetween,
        crossAxisAlignment: WrapCrossAlignment.center,
        spacing: 8,
        children: [
          Text(label, style: Theme.of(context).textTheme.titleMedium),
          if (trailing != null)
            Text(trailing!, style: Theme.of(context).textTheme.bodySmall),
        ],
      ),
      trailing: const Icon(Icons.chevron_right, color: AppColors.textSecondary),
      onTap: onTap,
    );
  }
}
