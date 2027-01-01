import 'package:courtiq/ui/core/delta_chip.dart';
import 'package:courtiq/ui/core/player_avatar.dart';
import 'package:courtiq/ui/core/theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('initials handle full names, single names and blanks', () {
    expect(initials('Mahin Sindhwani'), 'MS');
    expect(initials('  priya   rao  '), 'PR');
    expect(initials('Arjun'), 'AR');
    expect(initials('J'), 'J');
    expect(initials('   '), '?');
    expect(initials('🏸 Zoe'), 'ZO');
    expect(initials('Zoe 🏸 Park'), 'ZP');
    expect(initials('🏸'), '🏸');
    expect(initials('Éric Ünal'), 'ÉÜ');
  });

  testWidgets('DeltaChip shows a sign for gains and drops', (tester) async {
    for (final (change, text) in [(9, '+9'), (-9, '−9'), (0, '0')]) {
      await tester.pumpWidget(
        MaterialApp(
          theme: lightTheme,
          home: DeltaChip(change: change),
        ),
      );
      expect(find.text(text), findsOneWidget);
    }
  });
}
