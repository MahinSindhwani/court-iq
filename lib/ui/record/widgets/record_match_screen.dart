import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/segments.dart';
import '../../core/page_scaffold.dart';
import '../../core/error_message.dart';
import '../../core/loading.dart';
import '../../core/page.dart';
import '../../core/theme.dart';
import '../../session/view_models/session_view_model.dart';
import '../../stakes/view_models/stakes_view_model.dart';
import '../../stakes/widgets/stake_tile.dart';
import '../view_models/record_match_view_model.dart';

/// Records a new match, or edits the score of match [matchId], opened from
/// the screen at [from].
class RecordMatchScreen extends ConsumerWidget {
  const RecordMatchScreen({
    super.key,
    required this.groupId,
    this.matchId,
    this.from,
  });

  final String groupId;
  final String? matchId;
  final String? from;

  RecordKey get _key => (groupId: groupId, matchId: matchId);

  Future<void> _save(BuildContext context, WidgetRef ref) async {
    final saved = await ref
        .read(recordMatchViewModelProvider(_key).notifier)
        .save();
    if (!saved || !context.mounted) return;
    // Replaces the form in the browser's history, so Back doesn't reopen it.
    Router.neglect(
      context,
      () => context.go(
        matchId == null ? '/groups/$groupId/session' : '$from/matches/$matchId',
      ),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final editing = matchId != null;
    // Kept loaded so saving can read the open session, or the saved match.
    final session = ref.watch(openSessionProvider(groupId));
    final matches = ref.watch(matchesProvider(groupId));
    final match = ref.watch(recordMatchViewModelProvider(_key));
    final viewModel = ref.read(recordMatchViewModelProvider(_key).notifier);
    final message = editing
        ? (matches.hasValue && match == null ? 'This match was deleted.' : null)
        : session.hasValue && session.value == null
        ? 'The session has ended.'
        : match == null
        ? 'Make teams first.'
        : null;
    final stake = editing || match == null
        ? null
        : ref
              .watch(
                teamStakeProvider((
                  groupId: groupId,
                  teams: teamsKey(match.teamA, match.teamB),
                )),
              )
              .value;
    if (message == null && match == null) {
      return const PageScaffold(body: Loading());
    }
    return PageScaffold(
      title: editing ? 'Edit score' : 'Record match',
      body: message != null
          ? Center(
              child: Text(
                message,
                style: Theme.of(context).textTheme.bodySmall,
              ),
            )
          : _Form(
              match: match!,
              viewModel: viewModel,
              stake: stake == null
                  ? null
                  : StakeTile(
                      stake: stake,
                      subtitle: 'Play for the stake',
                      trailing: CupertinoSwitch(
                        activeTrackColor: context.colors.green,
                        value: match.playForStake,
                        onChanged: viewModel.setPlayForStake,
                      ),
                    ),
            ),
      bottom: message != null
          ? null
          : PageBottom(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (match!.error != null) ...[
                    ErrorMessage(error: match.error!),
                    const SizedBox(height: 8),
                  ],
                  FilledButton(
                    onPressed: match.canSave ? () => _save(context, ref) : null,
                    child: Text(
                      match.saving
                          ? 'Saving…'
                          : editing
                          ? 'Save changes'
                          : 'Save match',
                    ),
                  ),
                ],
              ),
            ),
    );
  }
}

class _Form extends StatelessWidget {
  const _Form({required this.match, required this.viewModel, this.stake});

  final RecordMatch match;
  final RecordMatchViewModel viewModel;
  final Widget? stake;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return PageList(
      children: [
        Text(match.title, style: text.bodySmall),
        const SizedBox(height: 14),
        Text(
          'Points per set',
          style: text.bodySmall?.copyWith(fontWeight: FontWeight.w600),
        ),
        const SizedBox(height: 8),
        Segments(
          labels: {for (final target in targets) target: '$target'},
          value: match.target,
          onChanged: viewModel.setTarget,
        ),
        const SizedBox(height: 12),
        Card(
          margin: EdgeInsets.zero,
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 4),
            child: Column(
              children: [
                _TeamHeader(playersA: match.playersA, playersB: match.playersB),
                for (final (index, _) in match.sets.indexed) ...[
                  if (index > 0) const Divider(indent: 12, endIndent: 12),
                  _SetRow(index: index, match: match, viewModel: viewModel),
                ],
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),
        OutlinedButton.icon(
          onPressed: match.canAddSet ? viewModel.addSet : null,
          icon: const Icon(CupertinoIcons.add),
          label: const Text('Add set'),
        ),
        const SizedBox(height: 12),
        _Summary(
          title: match.summary,
          subtitle: match.setsWon,
          draw: match.allSquare,
        ),
        if (stake != null) ...[const SizedBox(height: 12), stake!],
      ],
    );
  }
}

/// Each team's players, one per line, above the score columns.
class _TeamHeader extends StatelessWidget {
  const _TeamHeader({required this.playersA, required this.playersB});

  final List<String> playersA;
  final List<String> playersB;

  @override
  Widget build(BuildContext context) {
    final style = Theme.of(context).textTheme.bodySmall
        ?.copyWith(color: context.colors.text, fontWeight: FontWeight.w700);
    Widget team(List<String> players) => Expanded(
      child: Column(
        children: [
          for (final name in players)
            Text(
              name,
              style: style,
              textAlign: TextAlign.center,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
        ],
      ),
    );
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 12, 12, 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [team(playersA), const SizedBox(width: 12), team(playersB)],
      ),
    );
  }
}

class _SetRow extends StatelessWidget {
  const _SetRow({
    required this.index,
    required this.match,
    required this.viewModel,
  });

  final int index;
  final RecordMatch match;
  final RecordMatchViewModel viewModel;

  @override
  Widget build(BuildContext context) {
    final set = match.sets[index];
    final problem = match.problem(index);
    final wrong = match.wrong(index);
    Color color(int points, int other) => wrong
        ? context.colors.coralText
        : problem != null
        ? context.colors.text
        : points > other
        ? context.colors.green
        : context.colors.textSecondary;
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 2, 12, 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // The label has its own line, so the steppers fit a small phone.
          SizedBox(
            height: 40,
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    'SET ${index + 1}',
                    style: Theme.of(context).textTheme.labelSmall,
                  ),
                ),
                if (match.canRemoveSet)
                  IconButton(
                    icon: const Icon(CupertinoIcons.xmark, size: 20),
                    tooltip: 'Remove set',
                    onPressed: () => viewModel.removeSet(index),
                  ),
              ],
            ),
          ),
          Row(
            children: [
              Expanded(
                child: _Stepper(
                  points: set.a,
                  color: color(set.a, set.b),
                  onChanged: (points) =>
                      viewModel.setPoints(index, teamA: true, points: points),
                  onMinus: () => viewModel.removePoint(index, teamA: true),
                  onPlus: () => viewModel.addPoint(index, teamA: true),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _Stepper(
                  points: set.b,
                  color: color(set.b, set.a),
                  onChanged: (points) =>
                      viewModel.setPoints(index, teamA: false, points: points),
                  onMinus: () => viewModel.removePoint(index, teamA: false),
                  onPlus: () => viewModel.addPoint(index, teamA: false),
                ),
              ),
            ],
          ),
          if (problem != null)
            Padding(
              padding: const EdgeInsets.only(top: 6),
              child: Text(
                problem,
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: wrong ? context.colors.coralText : null,
                  fontWeight: wrong ? FontWeight.w500 : null,
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// − and + around a field where the score can also be typed.
class _Stepper extends StatelessWidget {
  const _Stepper({
    required this.points,
    required this.color,
    required this.onChanged,
    required this.onMinus,
    required this.onPlus,
  });

  final int points;
  final Color color;
  final ValueChanged<int> onChanged;
  final VoidCallback onMinus;
  final VoidCallback onPlus;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        _StepButton(
          icon: CupertinoIcons.minus,
          tooltip: 'Minus a point',
          onTap: onMinus,
        ),
        Flexible(
          child: SizedBox(
            width: 52,
            child: MediaQuery.withClampedTextScaling(
              maxScaleFactor: 1.2,
              child: _ScoreField(
                points: points,
                color: color,
                onChanged: onChanged,
              ),
            ),
          ),
        ),
        _StepButton(
          icon: CupertinoIcons.add,
          tooltip: 'Add a point',
          onTap: onPlus,
        ),
      ],
    );
  }
}

class _StepButton extends StatelessWidget {
  const _StepButton({
    required this.icon,
    required this.tooltip,
    required this.onTap,
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return IconButton.filledTonal(
      icon: Icon(icon, size: 20),
      tooltip: tooltip,
      onPressed: onTap,
      style: IconButton.styleFrom(
        minimumSize: const Size(44, 44),
        fixedSize: const Size(44, 44),
        padding: EdgeInsets.zero,
        backgroundColor: context.colors.background,
        foregroundColor: context.colors.text,
      ),
    );
  }
}

/// The score as a number field, kept in step with the steppers.
class _ScoreField extends StatefulWidget {
  const _ScoreField({
    required this.points,
    required this.color,
    required this.onChanged,
  });

  final int points;
  final Color color;
  final ValueChanged<int> onChanged;

  @override
  State<_ScoreField> createState() => _ScoreFieldState();
}

class _ScoreFieldState extends State<_ScoreField> {
  late final _controller = TextEditingController(text: '${widget.points}');

  @override
  void didUpdateWidget(_ScoreField oldWidget) {
    super.didUpdateWidget(oldWidget);
    // An empty field while typing stands for 0, so it is left alone.
    final typed = int.tryParse(_controller.text) ?? 0;
    if (typed != widget.points) _controller.text = '${widget.points}';
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return TextField(
      controller: _controller,
      keyboardType: TextInputType.number,
      inputFormatters: [
        FilteringTextInputFormatter.digitsOnly,
        LengthLimitingTextInputFormatter(2),
      ],
      textAlign: TextAlign.center,
      onTap: () => _controller.selection = TextSelection(
        baseOffset: 0,
        extentOffset: _controller.text.length,
      ),
      onChanged: (text) => widget.onChanged(int.tryParse(text) ?? 0),
      style: TextStyle(
        fontSize: 28,
        fontWeight: FontWeight.w700,
        color: widget.color,
        fontFeatures: tabularFigures,
      ),
      decoration: const InputDecoration(
        isDense: true,
        border: InputBorder.none,
        enabledBorder: InputBorder.none,
        focusedBorder: InputBorder.none,
        filled: false,
        contentPadding: EdgeInsets.symmetric(vertical: 6),
      ),
    );
  }
}

class _Summary extends StatelessWidget {
  const _Summary({
    required this.title,
    required this.subtitle,
    required this.draw,
  });

  final String title;
  final String subtitle;

  /// A level score: the draw icon on grey, as on Match result.
  final bool draw;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        child: Row(
          children: [
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: draw ? context.colors.track : context.colors.greenTint,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(
                draw ? CupertinoIcons.equal_circle : CupertinoIcons.rosette,
                color: draw
                    ? context.colors.textSecondary
                    : context.colors.green,
                size: 20,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: text.titleMedium),
                  const SizedBox(height: 2),
                  Text(subtitle, style: text.bodySmall),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
