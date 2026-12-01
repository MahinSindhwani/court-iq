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
    final tint = tints[sum % tints.length];
    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(color: tint.background, shape: BoxShape.circle),
      child: Text(
        initials(name),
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
  final words = name.trim().split(RegExp(r'\s+'));
  if (words.first.isEmpty) return '?';
  final letters = words.length > 1
      ? '${words[0][0]}${words[1][0]}'
      : words[0].substring(0, words[0].length < 2 ? 1 : 2);
  return letters.toUpperCase();
}
