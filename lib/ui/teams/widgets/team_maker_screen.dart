import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/dialogs.dart';
import '../../core/segments.dart';
import '../../core/page_scaffold.dart';
import '../../../domain/models/match_type.dart';
import '../../core/loading.dart';
import '../../core/player_avatar.dart';
import '../../core/page.dart';
import '../../core/theme.dart';
import '../../stakes/view_models/stakes_view_model.dart';
import '../../stakes/widgets/add_stake_sheet.dart';
import '../../stakes/widgets/stake_tile.dart';
import '../view_models/team_maker_view_model.dart';

class TeamMakerScreen extends ConsumerWidget {
  const TeamMakerScreen({super.key, required this.groupId});

  final String groupId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final teams = ref.watch(teamMakerViewModelProvider(groupId));
    final viewModel = ref.read(teamMakerViewModelProvider(groupId).notifier);
    final stake = teams == null || !teams.enough
        ? null
        : ref
              .watch(
                teamStakeProvider((
                  groupId: groupId,
                  teams: teamsKey(teams.teamA, teams.teamB),
                )),
              )
              .value;
    return PageScaffold(
      title: 'Make teams',
      body: teams == null
          ? const Loading()
          : !teams.enough
          ? const SafeArea(
              child: EmptyState(
                icon: CupertinoIcons.person_badge_plus,
                title: 'Not enough players',
                message: 'Check in at least 2 players to make teams.',
              ),
            )
          : _Teams(
              teams: teams,
              viewModel: viewModel,
              stake: stake == null
                  ? null
                  : StakeTile(
                      stake: stake,
                      trailing: stake.canRemove
                          ? IconButton(
                              tooltip: 'Remove stake',
                              icon: const Icon(CupertinoIcons.xmark),
                              color: context.colors.textSecondary,
                              onPressed: () => ref
                                  .read(
                                    stakeViewModelProvider(groupId).notifier,
                                  )
                                  .remove(stake.id),
                            )
                          : null,
                    ),
            ),
      bottom: PageBottom(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: teams?.canReroll == true
                        ? viewModel.reroll
                        : null,
                    icon: const Icon(CupertinoIcons.shuffle),
                    label: const Text('Re-roll'),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: teams?.enough == true && stake == null
                        ? () => showSheet<void>(
                            context,
                            builder: (_) => AddStakeSheet(
                              groupId: groupId,
                              teamA: teams!.teamA,
                              teamB: teams.teamB,
                              players: everyone([
                                for (final uid in [
                                  ...teams.teamA,
                                  ...teams.teamB,
                                ])
                                  teams.name(uid),
                              ]),
                            ),
                          )
                        : null,
                    icon: const Icon(CupertinoIcons.gift),
                    label: const Text('Stake'),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            FilledButton(
              onPressed: teams?.enough == true
                  ? () => context.go('/groups/$groupId/session/teams/record')
                  : null,
              child: const Text('Start match'),
            ),
          ],
        ),
      ),
    );
  }
}

class _Teams extends StatelessWidget {
  const _Teams({required this.teams, required this.viewModel, this.stake});

  final TeamMaker teams;
  final TeamMakerViewModel viewModel;
  final Widget? stake;

  @override
  Widget build(BuildContext context) {
    final small = Theme.of(context).textTheme.bodySmall;
    return PageList(
      children: [
        Segments(
          labels: const {
            MatchType.singles: 'Singles',
            MatchType.doubles: 'Doubles',
          },
          value: teams.type,
          disabled: {if (!teams.canDoubles) MatchType.doubles},
          onChanged: viewModel.setType,
        ),
        const SizedBox(height: 14),
        Stack(
          children: [
            Column(
              children: [
                _TeamCard(
                  label: 'TEAM A',
                  average: teams.averageA(),
                  team: teams.teamA,
                  teams: teams,
                  onTap: viewModel.tap,
                ),
                const SizedBox(height: 14),
                _TeamCard(
                  label: 'TEAM B',
                  average: teams.averageB(),
                  team: teams.teamB,
                  teams: teams,
                  onTap: viewModel.tap,
                ),
              ],
            ),
            // Both cards are the same height, so the middle is the gap.
            const Positioned.fill(
              child: IgnorePointer(child: Center(child: _Versus())),
            ),
          ],
        ),
        const SizedBox(height: 14),
        _BalanceBar(fairness: teams.fairness, text: teams.balance),
        if (stake != null) ...[const SizedBox(height: 12), stake!],
        const SizedBox(height: 12),
        if (teams.sittingOut.isNotEmpty || teams.onBreak.isNotEmpty) ...[
          Text('Sitting out', style: small),
          const SizedBox(height: 6),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final uid in teams.sittingOut)
                _BenchPlayer(
                  name: teams.name(uid),
                  selected: teams.selected == uid,
                  onTap: () => viewModel.tap(uid),
                ),
              for (final name in teams.onBreak)
                _BenchPlayer(name: '$name (on a break)'),
            ],
          ),
          const SizedBox(height: 8),
        ],
        if (teams.hint.isNotEmpty) Text(teams.hint, style: small),
      ],
    );
  }
}

/// A player sitting out. Selected like a team player: green border, light
/// green fill.
class _BenchPlayer extends StatelessWidget {
  const _BenchPlayer({required this.name, this.selected = false, this.onTap});

  final String name;
  final bool selected;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final shape = StadiumBorder(
      side: selected
          ? BorderSide(color: context.colors.green, width: 2)
          : BorderSide.none,
    );
    return Material(
      color: selected
          ? context.colors.greenTint
          : onTap == null
          ? context.colors.track
          : context.colors.card,
      shape: shape,
      child: InkWell(
        onTap: onTap,
        customBorder: shape,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 11),
          child: Text(
            name,
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
              color: selected
                  ? context.colors.green
                  : onTap == null
                  ? context.colors.textSecondary
                  : context.colors.text,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ),
    );
  }
}

class _TeamCard extends StatelessWidget {
  const _TeamCard({
    required this.label,
    required this.average,
    required this.team,
    required this.teams,
    required this.onTap,
  });

  final String label;
  final String average;
  final List<String> team;
  final TeamMaker teams;
  final ValueChanged<String> onTap;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          children: [
            Row(
              children: [
                Expanded(child: Text(label, style: text.labelSmall)),
                Text('Avg ', style: text.bodySmall),
                Text(
                  average,
                  style: text.titleMedium?.copyWith(
                    fontFeatures: tabularFigures,
                  ),
                ),
              ],
            ),
            for (final uid in team) ...[
              const SizedBox(height: 8),
              _PlayerButton(
                name: teams.name(uid),
                rating: teams.rating(uid),
                selected: teams.selected == uid,
                onTap: () => onTap(uid),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _PlayerButton extends StatelessWidget {
  const _PlayerButton({
    required this.name,
    required this.rating,
    required this.selected,
    required this.onTap,
  });

  final String name;
  final String rating;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final shape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(12),
      side: selected
          ? BorderSide(color: context.colors.green, width: 2)
          : BorderSide.none,
    );
    return Material(
      color: selected ? context.colors.greenTint : context.colors.background,
      shape: shape,
      child: InkWell(
        onTap: onTap,
        customBorder: shape,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          child: Row(
            children: [
              PlayerAvatar(name: name),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  name,
                  style: text.titleMedium,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              Text(
                rating,
                style: text.labelLarge?.copyWith(fontFeatures: tabularFigures),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Versus extends StatelessWidget {
  const _Versus();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 54,
      height: 54,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: context.colors.text,
        shape: BoxShape.circle,
        border: Border.all(color: context.colors.background, width: 5),
      ),
      child: Text(
        'VS',
        textScaler: TextScaler.noScaling,
        style: TextStyle(
          color: context.colors.onFill,
          fontSize: 15,
          fontWeight: FontWeight.w700,
          letterSpacing: 0.5,
        ),
      ),
    );
  }
}

class _BalanceBar extends StatelessWidget {
  const _BalanceBar({required this.fairness, required this.text});

  final Fairness fairness;
  final String text;

  @override
  Widget build(BuildContext context) {
    final (background, color, icon) = switch (fairness) {
      Fairness.balanced => (
        context.colors.greenTint,
        context.colors.green,
        CupertinoIcons.equal_circle,
      ),
      Fairness.uneven => (
        context.colors.coralTint,
        context.colors.coralText,
        CupertinoIcons.exclamationmark_triangle,
      ),
      Fairness.cooked => (
        context.colors.coralText,
        context.colors.onFill,
        CupertinoIcons.flame_fill,
      ),
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        children: [
          Icon(icon, size: 18, color: color),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              text,
              style: TextStyle(color: color, fontWeight: FontWeight.w600),
            ),
          ),
        ],
      ),
    );
  }
}
