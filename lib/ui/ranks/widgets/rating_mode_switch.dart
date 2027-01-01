import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/segments.dart';
import '../../../domain/models/match_type.dart';
import '../view_models/ratings_view_model.dart';

/// Singles or Doubles, shared by the leaderboard and every profile screen.
class RatingModeSwitch extends ConsumerWidget {
  const RatingModeSwitch({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Segments(
      labels: const {
        MatchType.singles: 'Singles',
        MatchType.doubles: 'Doubles',
      },
      value: ref.watch(ratingModeProvider),
      onChanged: ref.read(ratingModeProvider.notifier).setMode,
    );
  }
}
