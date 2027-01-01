import 'dart:math';

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

import 'page.dart';
import 'theme.dart';

const _font = TextStyle(fontFamily: appFont);

/// One choice in an alert or an action sheet.
typedef Choice<T> = ({String label, T value, bool destructive});

/// An iOS alert. Returns the choice tapped.
Future<T?> showAlert<T>(
  BuildContext context, {
  required String title,
  required String message,
  required List<Choice<T>> choices,
}) => showCupertinoDialog<T>(
  context: context,
  builder: (context) => CupertinoAlertDialog(
    title: Text(title, style: _font),
    content: Text(message, style: _font),
    actions: [
      for (final choice in choices)
        CupertinoDialogAction(
          isDestructiveAction: choice.destructive,
          textStyle: choice.destructive
              ? _font.copyWith(color: context.colors.coralText)
              : _font,
          onPressed: () => Navigator.pop(context, choice.value),
          child: Text(choice.label),
        ),
    ],
  ),
);

/// Asks before an action. Returns true when the user confirms.
Future<bool> confirmDialog(
  BuildContext context, {
  required String title,
  required String message,
  required String action,
  bool destructive = true,
}) async {
  final confirmed = await showAlert(
    context,
    title: title,
    message: message,
    choices: [
      (label: 'Cancel', value: false, destructive: false),
      (label: action, value: true, destructive: destructive),
    ],
  );
  return confirmed ?? false;
}

/// An iOS action sheet. Returns the choice tapped, or null for Cancel.
Future<T?> showActions<T>(
  BuildContext context, {
  required String title,
  required List<Choice<T>> choices,
}) => showCupertinoModalPopup<T>(
  context: context,
  builder: (context) {
    final media = MediaQuery.of(context);
    // The sheet is as wide as the screen, which is too wide on a computer.
    return MediaQuery(
      data: media.copyWith(
        size: Size(min(media.size.width, 440), media.size.height),
      ),
      child: CupertinoActionSheet(
        title: Text(title, style: _font),
        actions: [
          for (final choice in choices)
            CupertinoActionSheetAction(
              isDestructiveAction: choice.destructive,
              onPressed: () => Navigator.pop(context, choice.value),
              child: Text(
                choice.label,
                style: choice.destructive
                    ? _font.copyWith(color: context.colors.coralText)
                    : _font,
              ),
            ),
        ],
        cancelButton: CupertinoActionSheetAction(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancel', style: _font),
        ),
      ),
    );
  },
);

/// A sheet that slides up over the whole app, tab bar included.
Future<T?> showSheet<T>(
  BuildContext context, {
  required WidgetBuilder builder,
}) {
  final dark = Theme.of(context).brightness == Brightness.dark;
  final theme = dark ? darkSheetTheme : lightTheme;
  return showModalBottomSheet<T>(
    context: context,
    useRootNavigator: true,
    isScrollControlled: true,
    backgroundColor: theme.scaffoldBackgroundColor,
    builder: (context) => Theme(
      data: theme,
      child: Builder(builder: builder),
    ),
  );
}

/// A sheet's title between Cancel and its action.
class SheetHeader extends StatelessWidget {
  const SheetHeader({super.key, required this.title, this.action});

  final String title;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    return MediaQuery.withClampedTextScaling(
      maxScaleFactor: 1.3,
      child: SizedBox(
        height: scaled(context, 56, max: 1.3),
        child: NavigationToolbar(
          leading: TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          middle: Text(title, style: Theme.of(context).textTheme.titleMedium),
          trailing: action,
        ),
      ),
    );
  }
}
