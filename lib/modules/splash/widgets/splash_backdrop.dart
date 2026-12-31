import 'dart:math' as math;

import 'package:flutter/material.dart';

/// What the splash screen's blue uncovers: soft glows, fine wavy lines and
/// the app's bell as a watermark, all in the chosen theme's color.
class SplashBackdrop extends StatelessWidget {
  const SplashBackdrop({super.key});

  static const String markAsset = 'assets/icon/splash_mark.png';

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final isDark = colorScheme.brightness == Brightness.dark;
    final color = colorScheme.primary;

    return RepaintBoundary(
      child: ColoredBox(
        color: isDark ? colorScheme.surface : Colors.white,
        child: LayoutBuilder(
          builder: (context, box) {
            final size = math.min(box.maxWidth * 0.95, 380.0);
            return Stack(
              fit: StackFit.expand,
              children: [
                CustomPaint(painter: _LinesPainter(color: color, isDark: isDark)),
                Positioned(
                  right: -size * 0.2,
                  bottom: -size * 0.1,
                  width: size,
                  height: size,
                  child: Transform.rotate(
                    angle: -0.21,
                    child: Image.asset(
                      markAsset,
                      color: color.withValues(alpha: isDark ? 0.17 : 0.10),
                      filterQuality: FilterQuality.medium,
                      excludeFromSemantics: true,
                    ),
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _LinesPainter extends CustomPainter {
  const _LinesPainter({required this.color, required this.isDark});

  final Color color;
  final bool isDark;

  void _glow(Canvas canvas, Offset center, double radius, double alpha) {
    canvas.drawCircle(
      center,
      radius,
      Paint()
        ..shader = RadialGradient(
          colors: [color.withValues(alpha: alpha), color.withValues(alpha: 0)],
        ).createShader(Rect.fromCircle(center: center, radius: radius)),
    );
  }

  /// A band of lines around [y] that swing apart and cross again.
  void _band(Canvas canvas, Size size, double y, double height, double alpha) {
    const lines = 11;
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1
      ..shader = LinearGradient(
        colors: [
          color.withValues(alpha: alpha * 0.25),
          color.withValues(alpha: alpha),
          color.withValues(alpha: alpha * 0.35),
        ],
      ).createShader(Offset.zero & size);
    for (var i = 0; i < lines; i++) {
      final t = i / (lines - 1) * 2 - 1; // -1 … 1 across the band
      final path = Path();
      for (var x = 0.0; x <= size.width + 6; x += 6) {
        final a = x / size.width * math.pi * 2;
        final dy = math.sin(a * 0.8 + 0.6) * height * 0.55 +
            t * math.cos(a * 0.75) * height * 0.5 +
            math.sin(a * 1.6 + t * 1.2) * height * 0.12;
        final point = Offset(x, y - x * 0.12 + dy);
        x == 0
            ? path.moveTo(point.dx, point.dy)
            : path.lineTo(point.dx, point.dy);
      }
      canvas.drawPath(path, paint);
    }
  }

  @override
  void paint(Canvas canvas, Size size) {
    canvas.clipRect(Offset.zero & size);
    final w = size.width, h = size.height;
    _glow(canvas, Offset(w * 0.1, 0), w * 0.95, isDark ? 0.30 : 0.15);
    _glow(canvas, Offset(w, h), w * 1.05, isDark ? 0.24 : 0.13);
    _band(canvas, size, h * 0.15, 90, isDark ? 0.30 : 0.20);
    _band(canvas, size, h * 0.66, 120, isDark ? 0.24 : 0.16);
  }

  @override
  bool shouldRepaint(_LinesPainter oldDelegate) =>
      oldDelegate.color != color || oldDelegate.isDark != isDark;
}
