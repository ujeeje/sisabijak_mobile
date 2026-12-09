import 'package:flutter/material.dart';

/// Custom [PageRoute] for bottom navigation tab switches that coordinates
/// both the incoming and outgoing screens horizontally:
/// - Moving right (`direction == 1`): outgoing slides left (`0 -> -1`),
///   incoming slides in from the right (`+1 -> 0`).
/// - Moving left (`direction == -1`): outgoing slides right (`0 -> +1`),
///   incoming slides in from the left (`-1 -> 0`).
class TabSlidePageRoute<T> extends PageRoute<T> {
  final WidgetBuilder builder;
  final int direction;
  final bool animateEntry;
  int _exitDirection = 0;

  TabSlidePageRoute({
    required this.builder,
    required this.direction,
    this.animateEntry = true,
    super.settings,
  });

  @override
  Color? get barrierColor => null;

  @override
  String? get barrierLabel => null;

  @override
  bool get maintainState => true;

  @override
  Duration get transitionDuration =>
      animateEntry ? const Duration(milliseconds: 260) : Duration.zero;

  @override
  Duration get reverseTransitionDuration => const Duration(milliseconds: 220);

  @override
  void didChangeNext(Route<dynamic>? nextRoute) {
    super.didChangeNext(nextRoute);
    if (nextRoute is TabSlidePageRoute) {
      _exitDirection = nextRoute.direction;
    } else {
      _exitDirection = 0;
    }
  }

  @override
  Widget buildPage(
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
  ) {
    return builder(context);
  }

  @override
  Widget buildTransitions(
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) {
    Widget current = child;

    // Outgoing slide when another bottom tab replaces this screen.
    current = AnimatedBuilder(
      animation: secondaryAnimation,
      builder: (context, inner) {
        if (_exitDirection == 0 || secondaryAnimation.value == 0.0) {
          return inner!;
        }
        final curved = Curves.easeOutCubic.transform(secondaryAnimation.value);
        return FractionalTranslation(
          translation: Offset(-_exitDirection * curved, 0.0),
          child: inner,
        );
      },
      child: current,
    );

    // Incoming slide when this screen enters.
    if (animateEntry && direction != 0) {
      current = AnimatedBuilder(
        animation: animation,
        builder: (context, inner) {
          if (animation.value == 1.0) {
            return inner!;
          }
          final curved = Curves.easeOutCubic.transform(animation.value);
          return FractionalTranslation(
            translation: Offset(direction * (1.0 - curved), 0.0),
            child: inner,
          );
        },
        child: current,
      );
    }

    return current;
  }
}

/// Builds a horizontal slide [PageRoute] between bottom navigation tabs.
Route<T> buildBottomTabSlideRoute<T>({
  required Widget page,
  required int fromIndex,
  required int toIndex,
}) {
  final int direction = toIndex > fromIndex
      ? 1
      : (toIndex < fromIndex ? -1 : 0);
  return TabSlidePageRoute<T>(
    builder: (_) => page,
    direction: direction,
    animateEntry: direction != 0,
  );
}

/// Builds the initial root tab route (e.g. after login / session restore) so the
/// very first tab switch out of Home also slides the outgoing Home page cleanly.
Route<T> buildInitialTabRoute<T>({required Widget page}) {
  return TabSlidePageRoute<T>(
    builder: (_) => page,
    direction: 0,
    animateEntry: false,
  );
}
