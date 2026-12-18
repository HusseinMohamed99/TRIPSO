import 'dart:async';

import 'package:flutter/material.dart';
import 'package:tripso/mobile/screens/home/home_screen.dart';
import 'package:tripso/mobile/screens/on_boarding/pref_screen.dart';
import 'package:tripso/shared/components/navigator.dart';
import 'package:tripso/shared/constants/constants.dart';
import 'package:tripso/shared/network/cache_helper.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:tripso/shared/styles/colors.dart';
import 'package:tripso/shared/widget/atlas_widgets.dart';
import 'package:tripso/shared/localization/app_locale.dart';
import 'package:tripso/shared/components/show_toast.dart';
import 'package:tripso/shared/services/silent_restore.dart';

class SplashScreen extends StatelessWidget {
  static const String routeName = 'splash_screen';

  const SplashScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return const Scaffold(
      backgroundColor: TripColors.deepInk,
      body: SplashScreenBody(),
    );
  }
}

class SplashScreenBody extends StatefulWidget {
  const SplashScreenBody({super.key});

  @override
  State<SplashScreenBody> createState() => _SplashScreenBodyState();
}

class _SplashScreenBodyState extends State<SplashScreenBody>
    with SingleTickerProviderStateMixin {
  late final AnimationController _reveal;
  Timer? _navigationTimer;
  bool _restoreSettled = false;
  bool _revealDone = false;
  bool _disposed = false;

  Future<void> _attemptSilentRestore() async {
    try {
      final outcome = await SilentRestore().attemptOnFirstOpen().timeout(
        const Duration(milliseconds: 1500),
      );
      if (outcome == SilentRestoreOutcome.restored) {
        uId = CacheHelper.getData(key: 'uId') as String?;
        if (mounted) {
          showToast(
            text: context.tr('welcome_back'),
            state: ToastStates.success,
          );
        }
      }
    } catch (_) {
      // Guest path continues silently.
    }
    _restoreSettled = true;
    if (_revealDone && !_disposed) _go();
  }

  void _go() {
    _revealDone = true;
    if (!_restoreSettled || !mounted || _disposed) return;
    if (ModalRoute.of(context)?.isCurrent != true) return;
    navigateAndFinish(
      context,
      routeName: uId != null || CacheHelper.getData(key: 'Pref') == true
          ? CitiesScreen.routeName
          : PrefScreen.routeName,
    );
  }

  @override
  void initState() {
    super.initState();
    _reveal = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1100),
    )..forward();
    // No fixed 2s wait: navigate as soon as the reveal finishes and
    // the silent restore attempt (new phone) has answered or timed
    // out. Deep links queued by StartupLinks open right after.
    _navigationTimer = Timer(const Duration(milliseconds: 1150), _go);
    unawaited(_attemptSilentRestore());
  }

  @override
  void dispose() {
    _disposed = true;
    _navigationTimer?.cancel();
    _reveal.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    final atlas = Theme.of(context).copyWith(
      brightness: Brightness.dark,
      scaffoldBackgroundColor: TripColors.deepInk,
      colorScheme: const ColorScheme.dark(
        primary: TripColors.darkAirmailRed,
        onSurface: TripColors.paperText,
        surface: TripColors.deepInk,
      ),
    );
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Theme(
        data: atlas,
        child: ColoredBox(
          color: TripColors.deepInk,
          child: Center(
            child: AnimatedBuilder(
              animation: _reveal,
              builder: (context, child) {
                final progress = reduceMotion ? 1.0 : _reveal.value;
                final compass = const Interval(
                  0,
                  0.65,
                  curve: Curves.easeOutCubic,
                ).transform(progress);
                final word = const Interval(
                  0.2,
                  0.8,
                  curve: Curves.easeOut,
                ).transform(progress);
                final route = const Interval(
                  0.55,
                  1,
                  curve: Curves.easeOut,
                ).transform(progress);
                return Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Opacity(
                      opacity: compass,
                      child: Transform.scale(
                        scale: 0.8 + 0.2 * compass,
                        child: const CompassMark(size: 132),
                      ),
                    ),
                    const SizedBox(height: 18),
                    Opacity(
                      opacity: word,
                      child: Text.rich(
                        TextSpan(
                          children: [
                            const TextSpan(text: 'TRIPS'),
                            const TextSpan(
                              text: 'O',
                              style: TextStyle(
                                color: TripColors.darkAirmailRed,
                              ),
                            ),
                          ],
                        ),
                        style: GoogleFonts.dmSerifDisplay(
                          fontSize: 40,
                          fontWeight: FontWeight.w400,
                          color: TripColors.paperText,
                          letterSpacing: 2.4,
                          height: 1.1,
                        ),
                      ),
                    ),
                    const SizedBox(height: 8),
                    Opacity(
                      opacity: word,
                      child: Text(
                        context.tr('splash_tagline'),
                        style: GoogleFonts.outfit(
                          fontSize: 13,
                          color: TripColors.mutedSand,
                        ),
                      ),
                    ),
                    const SizedBox(height: 26),
                    SizedBox(
                      width: 170,
                      height: 10,
                      child: CustomPaint(painter: _SplashRoutePainter(route)),
                    ),
                  ],
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}

class _SplashRoutePainter extends CustomPainter {
  const _SplashRoutePainter(this.progress);
  final double progress;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = TripColors.darkAirmailRed
      ..strokeWidth = 1;
    final end = size.width * progress;
    for (double x = 0; x < end; x += 9) {
      canvas.drawLine(
        Offset(x, size.height / 2),
        Offset((x + 5).clamp(0, end), size.height / 2),
        paint,
      );
    }
    if (progress > 0) {
      canvas.drawCircle(
        Offset(end, size.height / 2),
        4 * progress,
        Paint()..color = TripColors.darkBrass,
      );
    }
  }

  @override
  bool shouldRepaint(_SplashRoutePainter old) => progress != old.progress;
}
