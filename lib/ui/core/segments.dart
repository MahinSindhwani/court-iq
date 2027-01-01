import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

import 'theme.dart';

/// The iOS switch between a few choices, with a thumb that slides.
class Segments<T extends Object> extends StatelessWidget {
  const Segments({
    super.key,
    required this.labels,
    required this.value,
    required this.onChanged,
    this.disabled = const {},
  });

  final Map<T, String> labels;
  final T value;
  final ValueChanged<T> onChanged;
  final Set<T> disabled;

  @override
  Widget build(BuildContext context) {
    return CupertinoSlidingSegmentedControl<T>(
      groupValue: value,
      disabledChildren: disabled,
      backgroundColor: AppColors.track,
      thumbColor: AppColors.card,
      onValueChanged: (value) {
        if (value != null) onChanged(value);
      },
      children: {
        for (final MapEntry(:key, :value) in labels.entries)
          key: Padding(
            padding: const EdgeInsets.symmetric(vertical: 7),
            child: Text(
              value,
              maxLines: 1,
              style: TextStyle(
                fontFamily: appFont,
                fontSize: 15,
                fontWeight: key == this.value
                    ? FontWeight.w600
                    : FontWeight.w500,
                color: disabled.contains(key)
                    ? AppColors.border
                    : AppColors.text,
              ),
            ),
          ),
      },
    );
  }
}
