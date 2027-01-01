import 'package:flutter/material.dart';

import 'theme.dart';

/// A coral flame with a win streak: "3" after a name, or "3-win streak". As a
/// [chip] it sits on a light coral pill, next to a rank badge.
class StreakMark extends StatelessWidget {
  const StreakMark({super.key, required this.text, this.chip = false});

  final String text;
  final bool chip;

  @override
  Widget build(BuildContext context) {
    final label = Text(
      text,
      style: const TextStyle(
        fontSize: 12,
        fontWeight: FontWeight.w700,
        color: AppColors.coralText,
        fontFeatures: tabularFigures,
      ),
    );
    final mark = Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        const Icon(
          Icons.local_fire_department,
          size: 15,
          color: AppColors.coral,
        ),
        const SizedBox(width: 2),
        // Only a chip has a width to fit in.
        if (chip) Flexible(child: label) else label,
      ],
    );
    if (!chip) return mark;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: AppColors.coralTint,
        borderRadius: BorderRadius.circular(999),
      ),
      child: mark,
    );
  }
}
