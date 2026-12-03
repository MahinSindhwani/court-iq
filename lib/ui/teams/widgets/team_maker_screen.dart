import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../domain/models/match_type.dart';
import '../../core/loading.dart';
import '../../core/player_avatar.dart';
import '../../core/theme.dart';
import '../view_models/team_maker_view_model.dart';

class TeamMakerScreen extends ConsumerWidget {
  const TeamMakerScreen({super.key, required this.groupId});

  final String groupId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final teams = ref.watch(teamMakerViewModelProvider(groupId));
    final viewModel = ref.read(teamMakerViewModelProvider(groupId).notifier);
    return Scaffold(
      appBar: AppBar(title: const Text('Make teams')),
      body: teams == null
          ? const Loading()
          : !teams.enough
          ? Center(
              child: Text(
                'Check in at least 2 players.',
                style: Theme.of(context).textTheme.bodySmall,
              ),
            )
          : _Teams(teams: teams, viewModel: viewModel),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              OutlinedButton.icon(
                onPressed: teams?.canReroll == true ? viewModel.reroll : null,
                icon: const Icon(Icons.casino_outlined),
                label: const Text('Re-roll'),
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
      ),
    );
  }
}

class _Teams extends StatelessWidget {
  const _Teams({required this.teams, required this.viewModel});

  final TeamMaker teams;
  final TeamMakerViewModel viewModel;

  @override
  Widget build(BuildContext context) {
    final small = Theme.of(context).textTheme.bodySmall;
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
      children: [
        SegmentedButton<MatchType>(
          showSelectedIcon: false,
          segments: [
            const ButtonSegment(
              value: MatchType.singles,
              label: Text('Singles'),
            ),
            ButtonSegment(
              value: MatchType.doubles,
              label: const Text('Doubles'),
              enabled: teams.canDoubles,
            ),
          ],
          selected: {teams.type},
          onSelectionChanged: (types) => viewModel.setType(types.first),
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
        const SizedBox(height: 12),
        if (teams.sittingOut.isNotEmpty || teams.onBreak.isNotEmpty) ...[
          Text('Sitting out', style: small),
          const SizedBox(height: 6),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final uid in teams.sittingOut)
                // Selected like a team player: green border, light green fill.
                ChoiceChip(
                  label: Text(teams.name(uid)),
                  selected: teams.selected == uid,
                  showCheckmark: false,
                  selectedColor: AppColors.greenTint,
                  labelStyle: TextStyle(
                    color: teams.selected == uid
                        ? AppColors.green
                        : AppColors.text,
                    fontWeight: FontWeight.w600,
                  ),
                  side: teams.selected == uid
                      ? const BorderSide(color: AppColors.green, width: 2)
                      : null,
                  onSelected: (_) => viewModel.tap(uid),
                ),
              for (final name in teams.onBreak)
                Chip(label: Text('$name (on a break)', style: small)),
            ],
          ),
          const SizedBox(height: 8),
        ],
        if (teams.hint.isNotEmpty) Text(teams.hint, style: small),
      ],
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
                    fontSize: 17,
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
          ? const BorderSide(color: AppColors.green, width: 2)
          : BorderSide.none,
    );
    return Material(
      color: selected ? AppColors.greenTint : AppColors.background,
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
        color: AppColors.text,
        shape: BoxShape.circle,
        border: Border.all(color: AppColors.background, width: 5),
      ),
      child: const Text(
        'VS',
        style: TextStyle(
          color: Colors.white,
          fontSize: 14,
          fontWeight: FontWeight.w800,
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
        AppColors.greenTint,
        AppColors.green,
        Icons.balance,
      ),
      Fairness.uneven => (
        AppColors.coralTint,
        AppColors.coralText,
        Icons.warning_amber_rounded,
      ),
      Fairness.cooked => (
        AppColors.coral,
        Colors.white,
        Icons.local_fire_department,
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
