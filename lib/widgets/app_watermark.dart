import 'dart:math' as math;

import 'package:flutter/material.dart';

/// The app's bell, large and faint in the bottom right corner, in the chosen
/// theme's color. Behind the splash screen's name and behind every tab.
class AppWatermark extends StatelessWidget {
  const AppWatermark({super.key});

  static const String asset = 'assets/icon/splash_mark.png';

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final isDark = colorScheme.brightness == Brightness.dark;

    return IgnorePointer(
      child: LayoutBuilder(
        builder: (context, box) {
          final size = math.min(box.maxWidth * 0.95, 380.0);
          return Stack(
            fit: StackFit.expand,
            children: [
              Positioned(
                right: -size * 0.2,
                bottom: -size * 0.1,
                width: size,
                height: size,
                child: Transform.rotate(
                  angle: -0.21,
                  child: Image.asset(
                    asset,
                    color: colorScheme.primary
                        .withValues(alpha: isDark ? 0.17 : 0.10),
                    filterQuality: FilterQuality.medium,
                    excludeFromSemantics: true,
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}
