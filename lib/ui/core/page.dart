import 'dart:math';

import 'package:flutter/material.dart';

import 'theme.dart';

/// The widest a page's content gets, so a computer screen shows a tidy
/// column instead of stretched cards.
const pageWidth = 640.0;

double _gutter(BuildContext context, double width) =>
    max(0, (MediaQuery.sizeOf(context).width - width) / 2);

/// Padding for a page's list. The list itself stays full width, so it scrolls
/// with the mouse anywhere on the page.
EdgeInsets pagePadding(
  BuildContext context, {
  double top = 4,
  double side = 16,
  double width = pageWidth,
}) {
  final gutter = _gutter(context, width) + side;
  return EdgeInsets.fromLTRB(gutter, top, gutter, 24);
}

/// Grows a fixed size with the reader's text size.
double scaled(BuildContext context, double size, {double max = 2}) =>
    size * (MediaQuery.textScalerOf(context).scale(100) / 100).clamp(1, max);

/// A short message at the bottom of the page.
void showMessage(ScaffoldMessengerState messenger, String text) {
  final wide = MediaQuery.sizeOf(messenger.context).width > pageWidth;
  messenger.showSnackBar(
    SnackBar(content: Text(text), width: wide ? 400 : null),
  );
}

/// The app bar, lined up with the page's content.
class PageBar extends StatelessWidget implements PreferredSizeWidget {
  const PageBar({super.key, this.title, this.actions});

  final Widget? title;
  final List<Widget>? actions;

  static const _height = 64.0;

  @override
  Size get preferredSize => const Size.fromHeight(_height);

  @override
  Widget build(BuildContext context) {
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: pageWidth),
        child: AppBar(toolbarHeight: _height, title: title, actions: actions),
      ),
    );
  }
}

/// Buttons fixed to the bottom of a page.
class PageBottom extends StatelessWidget {
  const PageBottom({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final gutter = _gutter(context, pageWidth) + 16;
    return SafeArea(
      child: Padding(
        padding: EdgeInsets.fromLTRB(gutter, 8, gutter, 16),
        child: child,
      ),
    );
  }
}

/// What a page says when it has nothing to show yet.
class EmptyState extends StatelessWidget {
  const EmptyState({
    super.key,
    required this.icon,
    required this.title,
    this.message,
    this.action,
  });

  final IconData icon;
  final String title;
  final String? message;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 64,
              height: 64,
              decoration: const BoxDecoration(
                color: AppColors.greenTint,
                shape: BoxShape.circle,
              ),
              child: Icon(icon, size: 30, color: AppColors.green),
            ),
            const SizedBox(height: 16),
            Text(title, textAlign: TextAlign.center, style: text.titleLarge),
            if (message != null) ...[
              const SizedBox(height: 6),
              ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 320),
                child: Text(
                  message!,
                  textAlign: TextAlign.center,
                  style: text.bodySmall,
                ),
              ),
            ],
            if (action != null) ...[const SizedBox(height: 24), action!],
          ],
        ),
      ),
    );
  }
}
