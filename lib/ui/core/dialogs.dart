import 'dart:ui' show SemanticsRole;

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

import 'page.dart';
import 'theme.dart';

/// One choice in an alert or an action sheet.
typedef Choice<T> = ({String label, T value, bool destructive});

/// Shows an [Alert]. Flutter's own iOS alerts and action sheets blur the page
/// behind them, and a browser can freeze for a moment while it prepares that.
/// These are solid from the first frame instead.
Future<T?> showAlertDialog<T>(
  BuildContext context, {
  required WidgetBuilder builder,
}) => showGeneralDialog<T>(
  context: context,
  barrierColor: _barrier(context),
  transitionDuration: const Duration(milliseconds: 150),
  pageBuilder: (context, _, _) => builder(context),
  transitionBuilder: (context, animation, _, child) =>
      animation.status == AnimationStatus.reverse
      ? FadeTransition(opacity: animation, child: child)
      : ScaleTransition(
          scale: animation
              .drive(CurveTween(curve: Curves.easeOut))
              .drive(Tween(begin: 1.05, end: 1)),
          child: child,
        ),
);

/// An iOS alert. Returns the choice tapped.
Future<T?> showAlert<T>(
  BuildContext context, {
  required String title,
  required String message,
  required List<Choice<T>> choices,
}) => showAlertDialog<T>(
  context,
  builder: (context) => Alert(
    title: title,
    content: Text(message, textAlign: TextAlign.center),
    actions: [
      for (final choice in choices)
        (
          label: choice.label,
          destructive: choice.destructive,
          onPressed: () => Navigator.pop(context, choice.value),
        ),
    ],
  ),
);

Color _barrier(BuildContext context) =>
    CupertinoDynamicColor.resolve(kCupertinoModalBarrierColor, context);

Color _surface(BuildContext context) =>
    Theme.of(context).brightness == Brightness.dark
    ? darkSheetTheme.colorScheme.surface
    : context.colors.card;

Color _line(BuildContext context) =>
    context.colors.text.withValues(alpha: 0.16);

typedef AlertAction = ({
  String label,
  bool destructive,
  VoidCallback? onPressed,
});

/// The box of an iOS alert: a title, its content and a row of buttons.
class Alert extends StatelessWidget {
  const Alert({
    super.key,
    required this.title,
    required this.content,
    required this.actions,
  });

  final String title;
  final Widget content;
  final List<AlertAction> actions;

  /// Whether two buttons fit next to each other.
  bool _sideBySide(BuildContext context, double width) =>
      actions.length == 2 &&
      actions.every((action) {
        final painter = TextPainter(
          text: TextSpan(text: action.label, style: _buttonText(context)),
          textDirection: TextDirection.ltr,
          textScaler: MediaQuery.textScalerOf(context),
        )..layout();
        final fits = painter.width <= width / 2 - 16;
        painter.dispose();
        return fits;
      });

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final width = MediaQuery.textScalerOf(context).scale(14) > 20
        ? 310.0
        : 270.0;
    final line = BorderSide(color: _line(context), width: 0.5);
    final buttons = [
      for (final action in actions)
        _ChoiceButton(
          label: action.label,
          destructive: action.destructive,
          onPressed: action.onPressed,
        ),
    ];
    return Padding(
      // Stays above the keyboard.
      padding: MediaQuery.viewInsetsOf(context),
      child: SafeArea(
        minimum: const EdgeInsets.all(20),
        child: Center(
          child: Semantics(
            role: SemanticsRole.alertDialog,
            scopesRoute: true,
            namesRoute: true,
            explicitChildNodes: true,
            label: title,
            child: SizedBox(
              width: width,
              child: Material(
                color: _surface(context),
                borderRadius: _radius,
                clipBehavior: Clip.antiAlias,
                child: SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Padding(
                        padding: const EdgeInsets.fromLTRB(16, 20, 16, 20),
                        child: Column(
                          children: [
                            Text(
                              title,
                              style: text.titleMedium,
                              textAlign: TextAlign.center,
                            ),
                            const SizedBox(height: 4),
                            content,
                          ],
                        ),
                      ),
                      if (_sideBySide(context, width))
                        DecoratedBox(
                          decoration: BoxDecoration(border: Border(top: line)),
                          child: Row(
                            children: [
                              Expanded(child: buttons.first),
                              SizedBox(
                                height: scaled(context, 46),
                                child: VerticalDivider(
                                  width: 0.5,
                                  thickness: 0.5,
                                  color: _line(context),
                                ),
                              ),
                              Expanded(child: buttons.last),
                            ],
                          ),
                        )
                      else
                        for (final button in buttons)
                          DecoratedBox(
                            decoration: BoxDecoration(
                              border: Border(top: line),
                            ),
                            child: button,
                          ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

const _radius = BorderRadius.all(Radius.circular(14));

TextStyle _buttonText(BuildContext context) =>
    Theme.of(context).textTheme.bodyLarge!.copyWith(fontSize: 17);

/// A button as wide as its alert or action sheet.
class _ChoiceButton extends StatelessWidget {
  const _ChoiceButton({
    required this.label,
    required this.onPressed,
    this.destructive = false,
    this.height = 46,
  });

  final String label;
  final VoidCallback? onPressed;
  final bool destructive;
  final double height;

  @override
  Widget build(BuildContext context) => TextButton(
    onPressed: onPressed,
    style: TextButton.styleFrom(
      foregroundColor: destructive
          ? context.colors.coralText
          : context.colors.green,
      overlayColor: context.colors.text,
      textStyle: _buttonText(context),
      minimumSize: Size.fromHeight(height),
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 10),
      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
      shape: const RoundedRectangleBorder(),
    ),
    child: Text(label, textAlign: TextAlign.center),
  );
}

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
  barrierColor: _barrier(context),
  builder: (context) => SafeArea(
    minimum: const EdgeInsets.all(8),
    child: ConstrainedBox(
      // As wide as the screen is too wide on a computer.
      constraints: const BoxConstraints(maxWidth: 424),
      child: Semantics(
        role: SemanticsRole.dialog,
        scopesRoute: true,
        namesRoute: true,
        explicitChildNodes: true,
        label: title,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Flexible(
              child: Material(
                color: _surface(context),
                borderRadius: _radius,
                clipBehavior: Clip.antiAlias,
                child: SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Padding(
                        padding: const EdgeInsets.all(14),
                        child: Text(
                          title,
                          style: Theme.of(context).textTheme.bodySmall,
                          textAlign: TextAlign.center,
                        ),
                      ),
                      for (final choice in choices)
                        DecoratedBox(
                          decoration: BoxDecoration(
                            border: Border(
                              top: BorderSide(
                                color: _line(context),
                                width: 0.5,
                              ),
                            ),
                          ),
                          child: _ChoiceButton(
                            label: choice.label,
                            destructive: choice.destructive,
                            height: 56,
                            onPressed: () =>
                                Navigator.pop(context, choice.value),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            ),
            const SizedBox(height: 8),
            Material(
              color: _surface(context),
              borderRadius: _radius,
              clipBehavior: Clip.antiAlias,
              child: _ChoiceButton(
                label: 'Cancel',
                height: 56,
                onPressed: () => Navigator.pop(context),
              ),
            ),
          ],
        ),
      ),
    ),
  ),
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
