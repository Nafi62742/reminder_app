import 'dart:math' as math;

import 'package:flutter/material.dart';

/// The splash screen's fixed brand colors. They don't follow the chosen
/// theme, because the phone's own launch screen can't either.
class SplashColors {
  SplashColors._();

  /// Top and bottom of the header's gradient.
  static const Color top = Color(0xFF1565E8);
  static const Color bottom = Color(0xFF031A5E);

  /// The one plain color of the phone's launch screen, the middle of the
  /// gradient. Keep it the same as `flutter_native_splash` in pubspec.yaml.
  static const Color launch = Color(0xFF0C40A3);

  static const Color logoBack = Color(0xFFF3F5F7);
}

/// The blue that fills the screen at first, then rolls up into the curved
/// header. Its bottom edge is a gentle wave while it moves.
class SplashBluePainter extends CustomPainter {
  SplashBluePainter({
    required this.motion,
    required this.plain,
    required this.height,
    required this.wave,
    required this.statusBar,
    required this.radius,
  }) : super(repaint: motion);

  final Animation<double> motion;

  /// How much of [SplashColors.launch] still covers the gradient (1 to 0).
  final double Function() plain;

  /// From the top of the screen to the bottom of the blue.
  final double Function() height;

  /// How strong the wave is (0 to 1).
  final double Function() wave;
  final double statusBar;
  final double radius;

  static const _waveHeight = 24.0;

  @override
  void paint(Canvas canvas, Size size) {
    final cover = plain();
    if (cover < 1) _paintGradient(canvas, size);
    if (cover > 0) {
      canvas.drawRect(
        Offset.zero & size,
        Paint()..color = SplashColors.launch.withValues(alpha: cover),
      );
    }
  }

  void _paintGradient(Canvas canvas, Size size) {
    final h = height();
    final w = size.width;
    final paint = Paint()
      ..shader = LinearGradient(
        colors: const [SplashColors.top, SplashColors.bottom],
        // Plain behind the status bar.
        stops: [statusBar / h, 1],
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
      ).createShader(Rect.fromLTWH(0, 0, w, h));

    final strength = wave();
    final r = math.min(radius, w / 2);
    final path = Path()..moveTo(0, 0);
    void add(double x, double y) {
      final phase = (x / w * 1.3 + motion.value * 1.6) * 2 * math.pi;
      path.lineTo(x, y + _waveHeight * strength * math.sin(phase));
    }

    const steps = 24;
    for (var i = 0; i <= steps; i++) {
      final a = i / steps * math.pi / 2;
      add(r - r * math.cos(a), h - r + r * math.sin(a));
    }
    for (var i = 1; i < steps; i++) {
      add(r + (w - 2 * r) * i / steps, h);
    }
    for (var i = steps; i >= 0; i--) {
      final a = i / steps * math.pi / 2;
      add(w - r + r * math.cos(a), h - r + r * math.sin(a));
    }
    path
      ..lineTo(w, 0)
      ..close();
    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(SplashBluePainter oldDelegate) => true;
}

/// Light passing once over the round logo. The logo is nearly white, so the
/// light has soft blue edges to be seen there.
class LogoShinePainter extends CustomPainter {
  LogoShinePainter(this.shine) : super(repaint: shine);

  final Animation<double> shine;

  @override
  void paint(Canvas canvas, Size size) {
    final t = shine.value;
    if (t <= 0 || t >= 1) return;
    final rect = Offset.zero & size;
    const edge = SplashColors.top;
    canvas.drawOval(
      rect,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topLeft,
          end: const Alignment(1, 0.3),
          colors: [
            edge.withValues(alpha: 0),
            edge.withValues(alpha: 0.22),
            Colors.white.withValues(alpha: 0.9),
            edge.withValues(alpha: 0.22),
            edge.withValues(alpha: 0),
          ],
          stops: const [0.28, 0.42, 0.5, 0.58, 0.72],
        ).createShader(rect.shift(Offset(size.width * (2.4 * t - 1.2), 0))),
    );
  }

  @override
  bool shouldRepaint(LogoShinePainter oldDelegate) =>
      oldDelegate.shine != shine;
}

/// Three rings of light going out from the logo once it is in its place.
class LogoRingsPainter extends CustomPainter {
  LogoRingsPainter({
    required this.rings,
    required this.center,
    required this.radius,
  }) : super(repaint: rings);

  final Animation<double> rings;
  final Offset center;
  final double radius;

  static const _reach = 125.0;

  @override
  void paint(Canvas canvas, Size size) {
    for (var i = 0; i < 3; i++) {
      final t = (rings.value - i * 0.16) / 0.68;
      if (t <= 0 || t >= 1) continue;
      canvas.drawCircle(
        center,
        radius + _reach * Curves.easeOutCubic.transform(t),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.5 * (1 - t) + 0.5
          ..color = Colors.white.withValues(alpha: 0.6 * (1 - t)),
      );
    }
  }

  @override
  bool shouldRepaint(LogoRingsPainter oldDelegate) =>
      oldDelegate.rings != rings ||
      oldDelegate.center != center ||
      oldDelegate.radius != radius;
}
