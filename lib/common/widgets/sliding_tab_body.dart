import 'package:flutter/material.dart';

/// Slides only the tab body horizontally (left <-> right) while keeping the
/// surrounding top bar and bottom navigation bar completely fixed in place.
class SlidingTabBody extends StatelessWidget {
  final int currentIndex;

  /// `+1` when moving to a tab on the right, `-1` when moving to a tab on the left.
  final int direction;
  final Widget child;
  final Duration duration;

  const SlidingTabBody({
    super.key,
    required this.currentIndex,
    required this.direction,
    required this.child,
    this.duration = const Duration(milliseconds: 260),
  });

  @override
  Widget build(BuildContext context) {
    final targetKey = ValueKey<int>(currentIndex);
    final double dir = direction >= 0 ? 1.0 : -1.0;

    return ClipRect(
      child: AnimatedSwitcher(
        duration: duration,
        switchInCurve: Curves.easeOutCubic,
        switchOutCurve: Curves.easeOutCubic,
        layoutBuilder: (currentChild, previousChildren) => Stack(
          fit: StackFit.expand,
          children: [...previousChildren, ?currentChild],
        ),
        transitionBuilder: (widget, animation) {
          final isIncoming = widget.key == targetKey;
          final beginOffset = isIncoming ? Offset(dir, 0.0) : Offset(-dir, 0.0);
          return SlideTransition(
            position: Tween<Offset>(
              begin: beginOffset,
              end: Offset.zero,
            ).animate(animation),
            child: widget,
          );
        },
        child: KeyedSubtree(key: targetKey, child: child),
      ),
    );
  }
}
