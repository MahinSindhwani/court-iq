import 'package:flutter/cupertino.dart';

/// A page that slides in from the right and goes back with a swipe from the
/// left edge. On a computer it appears at once: a slide across a whole
/// monitor feels slow.
class IosPage<T> extends Page<T> {
  const IosPage({super.key, required this.child});

  final Widget child;

  @override
  Route<T> createRoute(BuildContext context) => _IosRoute<T>(this);
}

class _IosRoute<T> extends PageRoute<T> with CupertinoRouteTransitionMixin<T> {
  _IosRoute(IosPage<T> page) : super(settings: page);

  static const _phoneWidth = 700.0;

  bool get _slides => MediaQuery.sizeOf(navigator!.context).width < _phoneWidth;

  @override
  Widget buildContent(BuildContext context) => (settings as IosPage<T>).child;

  @override
  String? get title => null;

  @override
  bool get maintainState => true;

  @override
  Duration get transitionDuration =>
      _slides ? const Duration(milliseconds: 400) : Duration.zero;

  @override
  Widget buildTransitions(
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) => _slides
      ? super.buildTransitions(context, animation, secondaryAnimation, child)
      : child;
}
