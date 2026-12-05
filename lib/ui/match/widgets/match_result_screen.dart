import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/confirm_dialog.dart';
import '../../core/delta_chip.dart';
import '../../core/error_message.dart';
import '../../core/loading.dart';
import '../../core/player_avatar.dart';
import '../../core/theme.dart';
import '../../stakes/view_models/stakes_view_model.dart';
import '../view_models/match_result_view_model.dart';

class MatchResultScreen extends ConsumerWidget {
  const MatchResultScreen({
    super.key,
    required this.groupId,
    required this.matchId,
    required this.from,
  });

  final String groupId;
  final String matchId;

  /// The screen it was opened from, where Done and Back return.
  final String from;

  MatchKey get _key => (groupId: groupId, matchId: matchId);

  void _done(BuildContext context) => context.go(from);

  Future<void> _delete(
    BuildContext context,
    WidgetRef ref, {
    required bool isAdmin,
  }) async {
    final confirmed = await confirmDialog(
      context,
      title: 'Delete this match?',
      message: "It's removed for everyone. It can't be undone.",
      action: 'Delete',
    );
    if (!confirmed) return;
    final deleted = await ref
        .read(matchResultViewModelProvider(_key).notifier)
        .delete(isAdmin: isAdmin);
    if (deleted && context.mounted) _done(context);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final viewAsync = ref.watch(matchResultViewProvider(_key));
    final actions = ref.watch(matchActionsProvider(_key));
    final command = ref.watch(matchResultViewModelProvider(_key));
    final busy = command.isLoading;
    return Scaffold(
      appBar: AppBar(title: const Text('Match result')),
      body: viewAsync.when(
        loading: () => const Loading(),
        error: (error, stackTrace) => Center(child: ErrorMessage(error: error)),
        // While our own delete runs, the match disappears first.
        data: (view) => view == null
            ? busy
                  ? const Loading()
                  : Center(
                      child: Text(
                        'This match was deleted.',
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                    )
            : _Result(view: view),
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (command.hasError) ...[
                ErrorMessage(error: command.error!),
                const SizedBox(height: 8),
              ],
              if (actions.editLabel != null) ...[
                OutlinedButton.icon(
                  onPressed: busy
                      ? null
                      : () => context.go('$from/matches/$matchId/edit'),
                  icon: const Icon(Icons.edit_outlined),
                  label: Text(actions.editLabel!),
                ),
                const SizedBox(height: 12),
              ],
              if (actions.canDelete) ...[
                OutlinedButton.icon(
                  onPressed: busy
                      ? null
                      : () => _delete(
                          context,
                          ref,
                          isAdmin: viewAsync.value?.isAdmin ?? false,
                        ),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppColors.coralText,
                  ),
                  icon: const Icon(Icons.delete_outline),
                  label: const Text('Delete match'),
                ),
                const SizedBox(height: 12),
              ],
              FilledButton(
                onPressed: () => _done(context),
                child: const Text('Done'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Result extends StatelessWidget {
  const _Result({required this.view});

  final MatchResultView view;

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
      children: [
        _Winner(view: view),
        const SizedBox(height: 12),
        _Sets(view: view),
        if (view.stake != null) ...[
          const SizedBox(height: 12),
          _StakeBanner(stake: view.stake!, draw: view.draw),
        ],
        const SizedBox(height: 12),
        _Team(label: 'TEAM A', players: view.playersA),
        const SizedBox(height: 12),
        _Team(label: 'TEAM B', players: view.playersB),
      ],
    );
  }
}

/// Coral while someone owes, grey once a draw cancelled it.
class _StakeBanner extends StatelessWidget {
  const _StakeBanner({required this.stake, required this.draw});

  final StakeBanner stake;
  final bool draw;

  @override
  Widget build(BuildContext context) {
    final color = draw ? AppColors.textSecondary : AppColors.coralText;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: draw ? AppColors.track : AppColors.coralTint,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(Icons.redeem, color: color),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  stake.title,
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    color: color,
                  ),
                ),
                const SizedBox(height: 2),
                Text(stake.detail),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _Winner extends StatelessWidget {
  const _Winner({required this.view});

  final MatchResultView view;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
        child: Row(
          children: [
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: view.draw ? AppColors.track : AppColors.greenTint,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(
                view.draw ? Icons.handshake_outlined : Icons.emoji_events,
                color: view.draw ? AppColors.textSecondary : AppColors.green,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(view.title, style: text.titleMedium),
                  const SizedBox(height: 2),
                  Text(view.subtitle, style: text.bodySmall),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Sets extends StatelessWidget {
  const _Sets({required this.view});

  final MatchResultView view;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    Widget cell(String value, {TextStyle? style}) => Expanded(
      child: Text(
        value,
        style: style,
        textAlign: TextAlign.center,
        overflow: TextOverflow.ellipsis,
      ),
    );
    TextStyle score(bool won) => TextStyle(
      fontSize: 22,
      fontWeight: FontWeight.w800,
      color: won ? AppColors.green : AppColors.textSecondary,
      fontFeatures: tabularFigures,
    );
    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(12, 12, 12, 8),
        child: Column(
          children: [
            // The team cards below name the players.
            Row(
              children: [
                const SizedBox(width: 52),
                cell('TEAM A', style: text.labelSmall),
                cell('TEAM B', style: text.labelSmall),
              ],
            ),
            for (final set in view.sets)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 6),
                child: Row(
                  children: [
                    SizedBox(
                      width: 52,
                      child: Text(set.label, style: text.labelSmall),
                    ),
                    cell(set.a, style: score(set.aWon)),
                    cell(set.b, style: score(!set.aWon)),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _Team extends StatelessWidget {
  const _Team({required this.label, required this.players});

  final String label;
  final List<ResultPlayer> players;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(label, style: text.labelSmall),
            for (final player in players) ...[
              const SizedBox(height: 10),
              Row(
                children: [
                  PlayerAvatar(name: player.name),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      player.name,
                      style: text.titleMedium,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  Text(
                    player.rating,
                    style: text.labelLarge?.copyWith(
                      fontFeatures: tabularFigures,
                    ),
                  ),
                  const SizedBox(width: 8),
                  DeltaChip(change: player.change),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }
}
