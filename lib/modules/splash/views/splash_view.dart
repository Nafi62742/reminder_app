import 'dart:async';
import 'dart:math' as math;
import 'dart:ui' show lerpDouble;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';

import '../../../app/routes/app_routes.dart';
import '../../../core/constants/app_constants.dart';
import '../../../core/services/notification_service.dart';
import '../../shell/views/main_shell_view.dart';
import '../widgets/splash_backdrop.dart';
import '../widgets/splash_exit_route.dart';
import '../widgets/splash_painters.dart';

/// The app's logo and name while it starts, in the style of VaultBook.
///
/// The first frame is the phone's own launch screen: the round logo in the
/// middle of one plain blue. Light passes over the logo while it shrinks and
/// moves up to its place, where rings of light go out from it. The blue rolls
/// up behind it like a wave into a curved header, and the name comes in. Then
/// the main screen slides up over it all.
class SplashView extends StatefulWidget {
  const SplashView({super.key, required this.nextRoute});

  final String nextRoute;

  static const String logoAsset = 'assets/icon/splash_logo.png';

  /// How long everything moves, and how long the splash stays in all.
  static const motion = Duration(milliseconds: 2100);
  static const duration = Duration(milliseconds: 2300);

  /// Radius of the logo on the phone's launch screen: the largest circle
  /// Android allows there is 192 wide.
  static const launchRadius = 96.0;

  /// Reads the logo before the first frame. Without it that frame would have
  /// an empty circle, and the launch screen's logo would blink.
  static Future<void> loadLogo() {
    final done = Completer<void>();
    final stream =
        const AssetImage(logoAsset).resolve(ImageConfiguration.empty);
    late final ImageStreamListener listener;
    void finish() {
      if (!done.isCompleted) done.complete();
      stream.removeListener(listener);
    }

    listener = ImageStreamListener(
      (image, _) {
        image.dispose();
        finish();
      },
      onError: (_, _) => finish(),
    );
    stream.addListener(listener);
    return done.future;
  }

  @override
  State<SplashView> createState() => _SplashViewState();
}

class _SplashViewState extends State<SplashView>
    with SingleTickerProviderStateMixin {
  static const _curve = 115.0;

  late final AnimationController _motion =
      AnimationController(vsync: this, duration: SplashView.motion);
  Timer? _timer;

  Animation<double> _part(int from, int to, Curve curve) {
    final all = SplashView.motion.inMilliseconds;
    return CurvedAnimation(
      parent: _motion,
      curve: Interval(from / all, to / all, curve: curve),
    );
  }

  /// From the launch screen's one blue to the gradient.
  late final _gradient = _part(0, 400, Curves.easeInOutCubic);
  late final _shine = _part(60, 700, Curves.easeInOut);

  /// The logo shrinking and going to its place.
  late final _shrink = _part(200, 950, Curves.easeInOutCubic);
  late final _rings = _part(850, 1850, Curves.linear);

  /// The blue rolling up into the header, once the logo is in its place.
  late final _rollUp = _part(1000, 2100, Curves.easeInOutSine);
  late final _name = _part(1650, 2050, Curves.easeOutCubic);
  late final _tagline = _part(1750, 2100, Curves.easeOutCubic);

  @override
  void initState() {
    super.initState();
    final reminderId = _takeLaunchedReminder();
    if (reminderId != null) {
      // A ringing alarm doesn't wait for the splash.
      WidgetsBinding.instance.addPostFrameCallback((_) {
        Get.offAllNamed(AppRoutes.main);
        Get.toNamed(AppRoutes.alarmRinging, arguments: reminderId);
      });
      return;
    }
    _timer = Timer(SplashView.duration, _goOn);
  }

  int? _takeLaunchedReminder() {
    if (!Get.isRegistered<NotificationService>()) return null;
    final service = Get.find<NotificationService>();
    final reminderId = service.launchedReminderId;
    service.launchedReminderId = null;
    return reminderId;
  }

  void _goOn() {
    if (widget.nextRoute != AppRoutes.main) {
      Get.offAllNamed(widget.nextRoute);
      return;
    }
    final navigator = Navigator.of(context);
    final main = SplashExitRoute<void>(
      settings: const RouteSettings(name: AppRoutes.main),
      reducedMotion: MediaQuery.disableAnimationsOf(context),
      builder: (_) => const MainShellView(),
    );
    final splash = ModalRoute.of(context)!;
    if (splash.isCurrent) {
      navigator.pushAndRemoveUntil(main, (_) => false);
    } else {
      // An alarm was opened over the splash: it stays, with the main screen
      // below it.
      navigator.replace(oldRoute: splash, newRoute: main);
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) {
      _motion.value = 1;
    } else if (_motion.isDismissed) {
      _motion.forward();
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    _motion.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final size = MediaQuery.sizeOf(context);
    final top = MediaQuery.paddingOf(context).top;
    final header = size.height * 0.36;
    // Not larger on a tablet, where the logo would grow instead of shrink.
    final radius = math.min(size.width * 0.1575, 76.0);
    final overhang = radius * 1.2;
    final start = size.height / 2;
    final end = top + header + overhang - radius;

    return AnnotatedRegion<SystemUiOverlayStyle>(
      // White status bar icons, on the blue.
      value: SystemUiOverlayStyle.light.copyWith(
        statusBarColor: Colors.transparent,
      ),
      child: Material(
        child: Stack(
          fit: StackFit.expand,
          children: [
            const SplashBackdrop(),
            SingleChildScrollView(
              physics: const NeverScrollableScrollPhysics(),
              padding: const EdgeInsets.symmetric(horizontal: 28),
              child: Column(
                children: [
                  SizedBox(height: top + header + overhang + 20),
                  _RiseIn(
                    animation: _name,
                    child: Text(
                      AppConstants.appName,
                      style: TextStyle(
                        color: colorScheme.onSurface,
                        fontSize: 38,
                        height: 1.25,
                        fontWeight: FontWeight.w800,
                        letterSpacing: -0.9,
                      ),
                    ),
                  ),
                  const SizedBox(height: 8),
                  _RiseIn(
                    animation: _tagline,
                    child: Text(
                      'Your daily reminder companion',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: colorScheme.onSurfaceVariant,
                        fontSize: 16,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            CustomPaint(
              painter: SplashBluePainter(
                motion: _motion,
                plain: () => 1 - _gradient.value,
                // Its curve and wave start below the screen.
                height: () =>
                    top +
                    lerpDouble(size.height + _curve + 24, header, _rollUp.value)!,
                wave: () => math.sin(_rollUp.value * math.pi),
                statusBar: top,
                radius: _curve,
              ),
            ),
            CustomPaint(
              painter: LogoRingsPainter(
                rings: _rings,
                center: Offset(size.width / 2, end),
                radius: radius,
              ),
            ),
            AnimatedBuilder(
              animation: _shrink,
              builder: (context, logo) => Positioned(
                left: size.width / 2 - radius,
                top: lerpDouble(start, end, _shrink.value)! - radius,
                child: Transform.scale(
                  scale: lerpDouble(
                    SplashView.launchRadius / radius,
                    1,
                    _shrink.value,
                  )!,
                  child: logo,
                ),
              ),
              child: CustomPaint(
                foregroundPainter: LogoShinePainter(_shine),
                child: CircleAvatar(
                  radius: radius,
                  backgroundColor: SplashColors.logoBack,
                  backgroundImage: const AssetImage(SplashView.logoAsset),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Fades its child in while it rises a little into its place.
class _RiseIn extends StatelessWidget {
  const _RiseIn({required this.animation, required this.child});

  final Animation<double> animation;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return FadeTransition(
      opacity: animation,
      child: AnimatedBuilder(
        animation: animation,
        builder: (context, child) => Transform.translate(
          offset: Offset(0, 26 * (1 - animation.value)),
          child: child,
        ),
        child: child,
      ),
    );
  }
}
