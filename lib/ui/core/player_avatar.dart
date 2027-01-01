import 'package:flutter/material.dart';

import 'theme.dart';

class PlayerAvatar extends StatelessWidget {
  const PlayerAvatar({super.key, required this.name, this.size = 40});

  final String name;
  final double size;

  @override
  Widget build(BuildContext context) {
    // Summing the letters keeps a player's colour the same on every device.
    final sum = name.codeUnits.fold(0, (total, unit) => total + unit);
    final tint = context.colors.tints[sum % context.colors.tints.length];
    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(color: tint.background, shape: BoxShape.circle),
      child: Text(
        initials(name),
        // The circle doesn't grow with the text size, so neither do these.
        textScaler: TextScaler.noScaling,
        style: TextStyle(
          color: tint.foreground,
          fontSize: size * 0.35,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}

/// First letters of the first two words, or the first two letters of a
/// single word.
String initials(String name) {
  final words = nameWords(name);
  if (words.isEmpty) return '?';
  final letters = words.length > 1
      ? '${words[0].characters.first}${words[1].characters.first}'
      : '${words[0].characters.take(2)}';
  return letters.toUpperCase();
}

/// The words of a name that start with a letter or a number, so "🏸 Zoe" is
/// just Zoe. A name of only emoji keeps them.
List<String> nameWords(String name) {
  final words = name.trim().split(RegExp(r'\s+')).where((w) => w.isNotEmpty);
  final letters = words.where(
    (word) => word.startsWith(RegExp(r'[\p{L}\p{N}]', unicode: true)),
  );
  return (letters.isEmpty ? words : letters).toList();
}
