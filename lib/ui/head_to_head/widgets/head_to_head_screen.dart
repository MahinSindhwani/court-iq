import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../auth/view_models/auth_state_view_model.dart';
import '../../core/error_message.dart';
import '../../core/group_nav_bar.dart';
import '../../core/group_title.dart';
import '../../core/loading.dart';
import '../../core/player_avatar.dart';
import '../../core/theme.dart';
import '../../groups/view_models/group_view_model.dart';
import '../../ranks/widgets/rating_mode_switch.dart';
import '../view_models/head_to_head_view_model.dart';

/// A player's record against each opponent and with each partner. Without
/// [uid] it is yours.
class HeadToHeadScreen extends ConsumerWidget {
  const HeadToHeadScreen({super.key, required this.groupId, this.uid});

  final String groupId;
  final String? uid;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final groupName = ref.watch(groupProvider(groupId)).value?.name ?? '';
    final me = ref.watch(authStateProvider).value?.uid ?? '';
    final viewAsync = ref.watch(
      headToHeadProvider((groupId: groupId, uid: uid ?? me)),
    );
    final player = viewAsync.value?.name;
    return Scaffold(
      appBar: AppBar(
        title: GroupTitle(
          title: 'Head-to-head',
          groupName: player == null ? groupName : '$player · $groupName',
        ),
      ),
      body: viewAsync.when(
        skipLoadingOnReload: true,
        loading: () => const Loading(),
        error: (error, stackTrace) => Center(child: ErrorMessage(error: error)),
        data: (view) => ListView(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
          children: [
            const RatingModeSwitch(),
            if (view.against.isEmpty)
              Padding(
                padding: const EdgeInsets.all(32),
                child: Text(
                  view.empty,
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ),
            if (view.against.isNotEmpty)
              _Section(title: 'Against', rows: view.against),
            if (view.partners.isNotEmpty)
              _Section(title: 'With', rows: view.partners),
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

class _Section extends StatelessWidget {
  const _Section({required this.title, required this.rows});

  final String title;
  final List<HeadToHeadRow> rows;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SizedBox(height: 16),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 4),
          child: Text(
            title.toUpperCase(),
            style: Theme.of(context).textTheme.labelSmall,
          ),
        ),
        const SizedBox(height: 8),
        Card(
          margin: EdgeInsets.zero,
          child: Column(
            children: [
              for (final (index, row) in rows.indexed) ...[
                if (index > 0)
                  const Divider(
                    height: 1,
                    indent: 64,
                    color: AppColors.divider,
                  ),
                _Row(row: row),
              ],
            ],
          ),
        ),
      ],
    );
  }
}

class _Row extends StatelessWidget {
  const _Row({required this.row});

  final HeadToHeadRow row;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    const bold = TextStyle(
      fontSize: 14,
      fontWeight: FontWeight.w700,
      fontFeatures: tabularFigures,
    );
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: Row(
        children: [
          PlayerAvatar(name: row.fullName),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        row.name,
                        style: text.titleMedium,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    Text.rich(
                      TextSpan(
                        style: bold,
                        children: [
                          TextSpan(
                            text: row.wins,
                            style: const TextStyle(color: AppColors.green),
                          ),
                          TextSpan(
                            text: ' · ${row.draws} · ',
                            style: const TextStyle(
                              color: AppColors.textSecondary,
                            ),
                          ),
                          TextSpan(
                            text: row.losses,
                            style: const TextStyle(color: AppColors.coralText),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Row(
                  children: [
                    Expanded(child: _RecordBar(record: row.record)),
                    const SizedBox(width: 8),
                    Text(row.played, style: text.bodySmall),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Wins, draws and losses as one green, grey and coral bar.
class _RecordBar extends StatelessWidget {
  const _RecordBar({required this.record});

  final PlayerRecord record;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(999),
      child: SizedBox(
        height: 6,
        // Stretch so each part fills the bar's height; an empty ColoredBox
        // would otherwise shrink to nothing.
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (record.wins > 0)
              Expanded(
                flex: record.wins,
                child: const ColoredBox(color: AppColors.green),
              ),
            if (record.draws > 0)
              Expanded(
                flex: record.draws,
                child: const ColoredBox(color: AppColors.border),
              ),
            if (record.losses > 0)
              Expanded(
                flex: record.losses,
                child: const ColoredBox(color: AppColors.coral),
              ),
          ],
        ),
      ),
    );
  }
}
