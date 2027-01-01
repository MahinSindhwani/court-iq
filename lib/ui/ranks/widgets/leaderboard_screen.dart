import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/error_message.dart';
import '../../core/group_nav_bar.dart';
import '../../core/group_title.dart';
import '../../groups/view_models/group_view_model.dart';
import '../../core/loading.dart';
import '../../core/player_avatar.dart';
import '../../core/rank_badge.dart';
import '../../core/streak_mark.dart';
import '../../core/page.dart';
import '../../core/theme.dart';
import '../view_models/leaderboard_view_model.dart';
import 'rating_mode_switch.dart';

class LeaderboardScreen extends ConsumerWidget {
  const LeaderboardScreen({super.key, required this.groupId});

  final String groupId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final boardAsync = ref.watch(leaderboardProvider(groupId));
    final name = ref.watch(groupProvider(groupId)).value?.name ?? '';
    // Everyone's row, yours too, opens under the leaderboard, so its tab
    // stays selected and Back returns here.
    void open(String uid) =>
        context.go('/groups/$groupId/leaderboard/players/$uid');
    return Scaffold(
      appBar: PageBar(
        title: GroupTitle(title: 'Leaderboard', groupName: name),
      ),
      body: boardAsync.when(
        // Switching Singles and Doubles keeps the old board until the new one
        // is ready.
        skipLoadingOnReload: true,
        loading: () => const Loading(),
        error: (error, stackTrace) => Center(child: ErrorMessage(error: error)),
        data: (board) => ListView(
          padding: pagePadding(context),
          children: [
            const RatingModeSwitch(),
            const SizedBox(height: 12),
            if (board.podium.isEmpty)
              const _Empty()
            else
              _Podium(players: board.podium, onTap: open),
            if (board.me != null) ...[
              const SizedBox(height: 10),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 4),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        board.me!,
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                    ),
                    if (board.myStreak != null)
                      StreakMark(text: board.myStreak!),
                  ],
                ),
              ),
            ],
            if (board.rows.isNotEmpty) ...[
              const SizedBox(height: 12),
              _Rows(rows: board.rows, onTap: open),
            ],
            if (board.unranked.isNotEmpty)
              _Section(
                title: 'UNRANKED',
                child: _Rows(rows: board.unranked, onTap: open),
              ),
            if (board.inactive.isNotEmpty)
              _Section(
                title: 'INACTIVE',
                child: _Rows(rows: board.inactive, onTap: open, faded: true),
              ),
          ],
        ),
      ),
      bottomNavigationBar: GroupNavBar(
        groupId: groupId,
        current: GroupTab.leaderboard,
      ),
    );
  }
}

class _Empty extends StatelessWidget {
  const _Empty();

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Text(
          'Nobody is ranked yet. Play 5 games to get a rank.',
          textAlign: TextAlign.center,
          style: Theme.of(context).textTheme.bodySmall,
        ),
      ),
    );
  }
}

/// The top 3 on steps: 2nd on the left, 1st in the middle, 3rd on the right.
class _Podium extends StatelessWidget {
  const _Podium({required this.players, required this.onTap});

  final List<LeaderboardRow> players;
  final ValueChanged<String> onTap;

  @override
  Widget build(BuildContext context) {
    // Gold, silver and bronze steps; places missing from a short podium
    // stay empty so 1st is always in the middle.
    final steps = [
      (place: 1, height: 56.0, tint: tints[6]),
      (place: 0, height: 76.0, tint: tints[0]),
      (place: 2, height: 40.0, tint: tints[7]),
    ];
    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(12, 16, 12, 0),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            for (final step in steps)
              Expanded(
                child: step.place < players.length
                    ? _Step(
                        player: players[step.place],
                        first: step.place == 0,
                        height: step.height,
                        tint: step.tint,
                        onTap: onTap,
                      )
                    : const SizedBox(),
              ),
          ],
        ),
      ),
    );
  }
}

class _Step extends StatelessWidget {
  const _Step({
    required this.player,
    required this.first,
    required this.height,
    required this.tint,
    required this.onTap,
  });

  final LeaderboardRow player;
  final bool first;
  final double height;
  final ({Color background, Color foreground}) tint;
  final ValueChanged<String> onTap;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final avatar = PlayerAvatar(name: player.name, size: first ? 56 : 48);
    return InkWell(
      onTap: () => onTap(player.uid),
      borderRadius: BorderRadius.circular(12),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 4),
        child: Column(
          children: [
            if (first)
              Icon(Icons.workspace_premium, color: tint.foreground, size: 22),
            const SizedBox(height: 4),
            // Your spot gets a green ring.
            player.isMe
                ? Container(
                    padding: const EdgeInsets.all(2),
                    decoration: const BoxDecoration(
                      color: AppColors.green,
                      shape: BoxShape.circle,
                    ),
                    child: Container(
                      padding: const EdgeInsets.all(2),
                      decoration: const BoxDecoration(
                        color: AppColors.card,
                        shape: BoxShape.circle,
                      ),
                      child: avatar,
                    ),
                  )
                : avatar,
            const SizedBox(height: 6),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Flexible(
                  child: Text(
                    player.name,
                    style: text.titleMedium?.copyWith(fontSize: 14),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                if (player.streak != null) ...[
                  const SizedBox(width: 3),
                  StreakMark(text: player.streak!),
                ],
              ],
            ),
            Text(
              player.rating,
              style: const TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.w800,
                fontFeatures: tabularFigures,
              ),
            ),
            const SizedBox(height: 4),
            FittedBox(child: RankBadge(rank: player.rank)),
            const SizedBox(height: 6),
            Container(
              height: scaled(context, height),
              width: double.infinity,
              alignment: Alignment.topCenter,
              padding: const EdgeInsets.only(top: 8),
              decoration: BoxDecoration(
                color: tint.background,
                borderRadius: const BorderRadius.vertical(
                  top: Radius.circular(12),
                ),
              ),
              child: Text(
                player.place,
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w800,
                  color: tint.foreground,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Section extends StatelessWidget {
  const _Section({required this.title, required this.child});

  final String title;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4),
            child: Text(title, style: Theme.of(context).textTheme.labelSmall),
          ),
          const SizedBox(height: 8),
          child,
        ],
      ),
    );
  }
}

class _Rows extends StatelessWidget {
  const _Rows({required this.rows, required this.onTap, this.faded = false});

  final List<LeaderboardRow> rows;
  final ValueChanged<String> onTap;
  final bool faded;

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: EdgeInsets.zero,
      // No padding here: your green row reaches the card's edges.
      child: Column(
        children: [
          for (final (index, row) in rows.indexed) ...[
            if (index > 0) const Divider(indent: 16),
            _Row(row: row, onTap: () => onTap(row.uid), faded: faded),
          ],
        ],
      ),
    );
  }
}

class _Row extends StatelessWidget {
  const _Row({required this.row, required this.onTap, required this.faded});

  final LeaderboardRow row;
  final VoidCallback onTap;
  final bool faded;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final unranked = row.place.isEmpty && !faded;
    final color = faded ? AppColors.textSecondary : AppColors.text;
    return Material(
      color: row.isMe ? AppColors.greenTint : Colors.transparent,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          child: Row(
            children: [
              if (row.place.isNotEmpty)
                SizedBox(
                  width: scaled(context, 24),
                  child: Text(
                    row.place,
                    style: text.titleMedium?.copyWith(
                      color: AppColors.textSecondary,
                      fontFeatures: tabularFigures,
                    ),
                  ),
                ),
              PlayerAvatar(name: row.name),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Flexible(
                          child: Text(
                            row.isMe ? '${row.name} (you)' : row.name,
                            style: text.titleMedium?.copyWith(color: color),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        if (row.streak != null) ...[
                          const SizedBox(width: 6),
                          StreakMark(text: row.streak!),
                        ],
                      ],
                    ),
                    const SizedBox(height: 4),
                    unranked
                        ? Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(row.played, style: text.bodySmall),
                              const SizedBox(height: 8),
                              ClipRRect(
                                borderRadius: BorderRadius.circular(999),
                                child: LinearProgressIndicator(
                                  value: row.progress,
                                  minHeight: 6,
                                  color: AppColors.green,
                                  backgroundColor: row.isMe
                                      ? AppColors.card
                                      : AppColors.track,
                                ),
                              ),
                            ],
                          )
                        : Wrap(
                            spacing: 8,
                            runSpacing: 4,
                            crossAxisAlignment: WrapCrossAlignment.center,
                            children: [
                              if (!faded) RankBadge(rank: row.rank),
                              Text(row.played, style: text.bodySmall),
                            ],
                          ),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              if (!unranked)
                Text(
                  row.rating,
                  style: text.titleLarge?.copyWith(
                    color: color,
                    fontFeatures: tabularFigures,
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
