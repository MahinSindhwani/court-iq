import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

import 'page.dart';
import 'theme.dart';

/// A page with an iOS title bar. The main pages have a [large] title that
/// scrolls away with the content and leaves a small one in the bar.
class PageScaffold extends StatefulWidget {
  const PageScaffold({
    super.key,
    this.title = '',
    this.subtitle = '',
    this.large = false,
    this.onBack,
    this.backLabel,
    this.actions = const [],
    required this.body,
    this.bottom,
  });

  final String title;
  final String subtitle;
  final bool large;

  /// Where Back goes when there is no page underneath, as on a tab.
  final VoidCallback? onBack;
  final String? backLabel;
  final List<Widget> actions;

  /// Lists use [pagePadding], which leaves room for the bar.
  final Widget body;
  final Widget? bottom;

  @override
  State<PageScaffold> createState() => _PageScaffoldState();
}

class _PageScaffoldState extends State<PageScaffold> {
  static const _maxScale = 1.3;

  final _offset = ValueNotifier(0.0);

  @override
  void dispose() {
    _offset.dispose();
    super.dispose();
  }

  bool _scrolled(ScrollMetrics metrics, int depth) {
    if (depth == 0 && metrics.axis == Axis.vertical) {
      _offset.value = metrics.pixels;
    }
    return false;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      bottomNavigationBar: widget.bottom,
      body: Builder(
        builder: (context) {
          final media = MediaQuery.of(context);
          final bar = media.padding.top + scaled(context, 44, max: _maxScale);
          final large = widget.large
              ? scaled(
                  context,
                  widget.subtitle.isEmpty ? 50 : 72,
                  max: _maxScale,
                )
              : 0.0;
          return Stack(
            children: [
              NotificationListener<ScrollMetricsNotification>(
                onNotification: (note) => _scrolled(note.metrics, note.depth),
                child: NotificationListener<ScrollUpdateNotification>(
                  onNotification: (note) => _scrolled(note.metrics, note.depth),
                  child: MediaQuery(
                    data: media.copyWith(
                      padding: media.padding.copyWith(top: bar + large),
                    ),
                    child: widget.body,
                  ),
                ),
              ),
              Positioned.fill(
                child: MediaQuery.withClampedTextScaling(
                  maxScaleFactor: _maxScale,
                  child: ValueListenableBuilder(
                    valueListenable: _offset,
                    builder: (context, offset, _) => Stack(
                      children: [
                        if (widget.large)
                          Positioned(
                            top: bar - offset,
                            left: 0,
                            right: 0,
                            child: IgnorePointer(child: _largeTitle(context)),
                          ),
                        Positioned(
                          top: 0,
                          left: 0,
                          right: 0,
                          height: bar,
                          child: _bar(
                            context,
                            // The large title is gone under the bar.
                            collapsed: offset > (widget.large ? 40 : 0),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _largeTitle(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Padding(
      padding: pagePadding(context, top: 2).copyWith(top: 2, bottom: 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Semantics(
            header: true,
            child: Text(
              widget.title,
              style: text.headlineLarge,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
          if (widget.subtitle.isNotEmpty)
            Text(
              widget.subtitle,
              style: text.bodySmall,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
        ],
      ),
    );
  }

  Widget _bar(BuildContext context, {required bool collapsed}) {
    final text = Theme.of(context).textTheme;
    final canPop = ModalRoute.canPopOf(context) ?? false;
    final back = canPop
        ? () {
            Navigator.maybePop(context);
          }
        : widget.onBack;
    final showTitle = !widget.large || collapsed;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: context.colors.background,
        border: Border(
          bottom: BorderSide(
            color: collapsed ? context.colors.line : context.colors.background,
            width: 0.5,
          ),
        ),
      ),
      child: SafeArea(
        bottom: false,
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: pageWidth),
            child: NavigationToolbar(
              middleSpacing: 8,
              leading: back == null
                  ? null
                  : _BackButton(label: widget.backLabel, onPressed: back),
              middle: ExcludeSemantics(
                excluding: !showTitle,
                child: AnimatedOpacity(
                  opacity: showTitle ? 1 : 0,
                  duration: const Duration(milliseconds: 120),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        widget.title,
                        style: text.titleMedium,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      if (!widget.large && widget.subtitle.isNotEmpty)
                        Text(
                          widget.subtitle,
                          style: text.bodySmall?.copyWith(
                            fontSize: 12,
                            height: 1.2,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                    ],
                  ),
                ),
              ),
              trailing: Row(
                mainAxisSize: MainAxisSize.min,
                children: widget.actions,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _BackButton extends StatelessWidget {
  const _BackButton({required this.label, required this.onPressed});

  final String? label;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: 'Back',
      button: true,
      excludeSemantics: true,
      onTap: onPressed,
      child: CupertinoButton(
        padding: const EdgeInsets.only(left: 8, right: 12),
        onPressed: onPressed,
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(CupertinoIcons.back, size: 27, color: context.colors.green),
            if (label != null)
              Text(
                label!,
                style: Theme.of(context).textTheme.bodyLarge
                    ?.copyWith(color: context.colors.green),
              ),
          ],
        ),
      ),
    );
  }
}
