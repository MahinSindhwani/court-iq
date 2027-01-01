import 'dart:math';

import 'package:courtiq/ui/core/theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

double contrast(Color a, Color b) {
  final (x, y) = (a.computeLuminance(), b.computeLuminance());
  return (max(x, y) + 0.05) / (min(x, y) + 0.05);
}

void main() {
  final sheet = darkSheetTheme.extension<AppColors>()!;
  for (final (name, colors) in [
    ('light', AppColors.light),
    ('dark', AppColors.dark),
    ('dark sheet', sheet),
  ]) {
    test('$name text is readable', () {
      final pairs = {
        for (final surface in [colors.background, colors.card]) ...{
          'text on $surface': (colors.text, surface),
          'secondary on $surface': (colors.textSecondary, surface),
          'green on $surface': (colors.green, surface),
          'coral on $surface': (colors.coralText, surface),
        },
        'on green': (colors.onFill, colors.green),
        'on coral': (colors.onFill, colors.coralText),
        'on the VS circle': (colors.onFill, colors.text),
        'green on its tint': (colors.green, colors.greenTint),
        'coral on its tint': (colors.coralText, colors.coralTint),
        'secondary on your row': (colors.textSecondary, colors.greenTint),
        'switch': (colors.text, colors.track),
        'switch thumb': (colors.text, colors.thumb),
        for (final tint in colors.tints)
          'tint ${tint.foreground}': (tint.foreground, tint.background),
      };
      for (final MapEntry(:key, value: (text, behind)) in pairs.entries) {
        expect(contrast(text, behind), greaterThan(4.5), reason: key);
      }
    });
  }
}
