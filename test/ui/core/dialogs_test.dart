import 'package:courtiq/ui/core/dialogs.dart';
import 'package:courtiq/ui/core/theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late BuildContext context;

  Future<void> open(WidgetTester tester, {double text = 1}) async {
    tester.view.physicalSize = const Size(320, 568);
    tester.view.devicePixelRatio = 1;
    tester.platformDispatcher.textScaleFactorTestValue = text;
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await tester.pumpWidget(
      MaterialApp(
        theme: lightTheme,
        home: Builder(
          builder: (inner) {
            context = inner;
            return const Scaffold();
          },
        ),
      ),
    );
  }

  Future<bool> end() => confirmDialog(
    context,
    title: 'End the session?',
    message: 'No more matches can be recorded in it.',
    action: 'End session',
  );

  Future<int?> actions() => showActions(
    context,
    title: 'Zoe',
    choices: [
      (label: 'Put on a break', value: 1, destructive: false),
      (label: 'Check out', value: 2, destructive: true),
    ],
  );

  testWidgets('an alert is solid at once and returns the choice', (
    tester,
  ) async {
    await open(tester);
    final answer = end();
    await tester.pump();
    await tester.pump();
    expect(find.text('End the session?'), findsOne);
    expect(
      find.ancestor(
        of: find.text('End the session?'),
        matching: find.byType(FadeTransition),
      ),
      findsNothing,
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('End session'));
    await tester.pumpAndSettle();
    expect(await answer, isTrue);
    expect(find.text('End the session?'), findsNothing);
  });

  testWidgets('an action sheet returns the choice, or null for Cancel', (
    tester,
  ) async {
    await open(tester);
    var answer = actions();
    await tester.pumpAndSettle();
    await tester.tap(find.text('Check out'));
    await tester.pumpAndSettle();
    expect(await answer, 2);
    answer = actions();
    await tester.pumpAndSettle();
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(await answer, isNull);
  });

  testWidgets('both fit with large text, without blurring the page', (
    tester,
  ) async {
    await open(tester, text: 2);
    for (final show in [end, actions]) {
      show();
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(find.byType(BackdropFilter), findsNothing);
      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();
    }
  });
}
