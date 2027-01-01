import 'package:flutter/material.dart';

import '../../domain/models/rank.dart';
import 'theme.dart';

class RankBadge extends StatelessWidget {
  const RankBadge({super.key, required this.rank});

  final Rank rank;

  @override
  Widget build(BuildContext context) {
    // Rank and tints are both listed from highest to lowest.
    final tint = context.colors.tints[rank.index];
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
      decoration: BoxDecoration(
        color: tint.background,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        rank.label,
        style: TextStyle(
          color: tint.foreground,
          fontSize: 12,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}
