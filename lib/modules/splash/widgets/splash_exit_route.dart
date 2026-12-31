import 'package:flutter/material.dart';

/// Brings the main screen up over the splash screen like a card, with round
/// top corners until it is nearly in its place. With the phone's reduced
/// motion on, it fades in instead.
class SplashExitRoute<T> extends PageRouteBuilder<T> {
  SplashExitRoute({
    required WidgetBuilder builder,
    required bool reducedMotion,
    super.settings,
  }) : super(
          transitionDuration: reducedMotion ? fade : rise,
          pageBuilder: (context, _, _) =>
              RepaintBoundary(child: builder(context)),
          transitionsBuilder: (context, animation, _, child) => reducedMotion
              ? FadeTransition(opacity: animation, child: child)
              : _RisingCard(animation: animation, child: child),
        );

  static const rise = Duration(milliseconds: 850);
  static const fade = Duration(milliseconds: 300);
}

class _RisingCard extends StatelessWidget {
  const _RisingCard({required this.animation, required this.child});

  final Animation<double> animation;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: animation,
      builder: (context, child) {
        final below = 1 - Curves.easeInOutCubic.transform(animation.value);
        final moving = below > 0;
        final corners = BorderRadius.vertical(
          top: Radius.circular(40 * (below / 0.25).clamp(0.0, 1.0)),
        );
        return FractionalTranslation(
          translation: Offset(0, below),
          child: DecoratedBox(
            decoration: BoxDecoration(
              borderRadius: corners,
              boxShadow: [
                // Not blurred: that is slow on a surface this large.
                if (moving)
                  const BoxShadow(
                    color: Color(0x33031A5E),
                    offset: Offset(0, -3),
                  ),
              ],
            ),
            child: ClipRRect(
              borderRadius: corners,
              clipBehavior: moving ? Clip.antiAlias : Clip.none,
              child: child,
            ),
          ),
        );
      },
      child: child,
    );
  }
}
