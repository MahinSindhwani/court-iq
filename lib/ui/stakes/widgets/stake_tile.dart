import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

import '../../core/theme.dart';
import '../view_models/stakes_view_model.dart';

/// The stake on these teams: on the Team maker with a remove button, on
/// Record match with the "Play for the stake" switch as [trailing].
class StakeTile extends StatelessWidget {
  const StakeTile({
    super.key,
    required this.stake,
    this.subtitle,
    this.trailing,
  });

  final StakeCard stake;

  /// Shown instead of the stake's note.
  final String? subtitle;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(14, 10, 6, 10),
      decoration: BoxDecoration(
        color: context.colors.card,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: context.colors.coralText),
      ),
      child: Row(
        children: [
          Icon(CupertinoIcons.gift, color: context.colors.coralText),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  stake.label,
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    color: context.colors.coralText,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  subtitle ?? stake.note,
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ],
            ),
          ),
          ?trailing,
        ],
      ),
    );
  }
}
