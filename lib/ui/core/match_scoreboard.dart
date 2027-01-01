import 'package:flutter/material.dart';

import 'delta_chip.dart';
import 'page.dart';
import 'theme.dart';

/// One match as a scoreboard: each team on its own line with its points in
/// each set, the winner bold and green. [change] is a player's
/// rating change, shown on profiles.
class MatchScoreboard extends StatelessWidget {
  const MatchScoreboard({
    super.key,
    required this.top,
    required this.bottom,
    required this.topScores,
    required this.bottomScores,
    required this.topWon,
    required this.bottomWon,
    this.change,
    required this.onTap,
  });

  final String top;
  final String bottom;
  final List<String> topScores;
  final List<String> bottomScores;
  final bool topWon;
  final bool bottomWon;
  final int? change;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        child: Row(
          children: [
            Expanded(
              child: Column(
                children: [
                  _Team(
                    name: top,
                    scores: topScores,
                    won: topWon,
                    lost: bottomWon,
                  ),
                  const SizedBox(height: 6),
                  _Team(
                    name: bottom,
                    scores: bottomScores,
                    won: bottomWon,
                    lost: topWon,
                  ),
                ],
              ),
            ),
            if (change != null) ...[
              const SizedBox(width: 12),
              DeltaChip(change: change!),
            ],
          ],
        ),
      ),
    );
  }
}

class _Team extends StatelessWidget {
  const _Team({
    required this.name,
    required this.scores,
    required this.won,
    required this.lost,
  });

  final String name;
  final List<String> scores;
  final bool won;
  final bool lost;

  @override
  Widget build(BuildContext context) {
    final color = won
        ? context.colors.green
        : lost
        ? context.colors.textSecondary
        : context.colors.text;
    final style = TextStyle(
      fontSize: 15,
      fontWeight: won ? FontWeight.w700 : FontWeight.w400,
      color: color,
      fontFeatures: tabularFigures,
    );
    final scoreWidth = scaled(context, 27, max: 1.3);
    final label = Text(
      name,
      style: style,
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
    );
    final points = [
      for (final score in scores)
        SizedBox(
          width: scoreWidth,
          child: MediaQuery.withClampedTextScaling(
            maxScaleFactor: 1.3,
            child: Text(score, style: style, textAlign: TextAlign.right),
          ),
        ),
    ];
    return LayoutBuilder(
      builder: (context, constraints) {
        final room = constraints.maxWidth - scoreWidth * scores.length;
        if (room >= scaled(context, 64)) {
          return Row(
            children: [
              Expanded(child: label),
              ...points,
            ],
          );
        }
        // Many sets on a small phone: the points go under the name.
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            label,
            Wrap(alignment: WrapAlignment.end, children: points),
          ],
        );
      },
    );
  }
}
