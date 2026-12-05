import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../domain/models/match_type.dart';
import '../view_models/ratings_view_model.dart';

/// Singles or Doubles, shared by the leaderboard and every profile screen.
class RatingModeSwitch extends ConsumerWidget {
  const RatingModeSwitch({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return SegmentedButton<MatchType>(
      showSelectedIcon: false,
      segments: const [
        ButtonSegment(value: MatchType.singles, label: Text('Singles')),
        ButtonSegment(value: MatchType.doubles, label: Text('Doubles')),
      ],
      selected: {ref.watch(ratingModeProvider)},
      onSelectionChanged: (modes) =>
          ref.read(ratingModeProvider.notifier).setMode(modes.first),
    );
  }
}
