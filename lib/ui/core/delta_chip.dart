import 'package:flutter/material.dart';

import 'theme.dart';

class DeltaChip extends StatelessWidget {
  const DeltaChip({super.key, required this.change});

  final int change;

  @override
  Widget build(BuildContext context) {
    final (text, background, foreground) = switch (change) {
      > 0 => ('+$change', context.colors.greenTint, context.colors.green),
      < 0 => (
        '−${-change}',
        context.colors.coralTint,
        context.colors.coralText,
      ),
      _ => ('0', context.colors.track, context.colors.textSecondary),
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        text,
        style: TextStyle(
          color: foreground,
          fontSize: 12,
          fontWeight: FontWeight.w700,
          fontFeatures: tabularFigures,
        ),
      ),
    );
  }
}
