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
import 'package:tripso/shared/widget/route_motif.dart';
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
                final motif = const Interval(
                  0,
                  0.85,
                  curve: Curves.easeOutCubic,
                ).transform(progress);
                final word = const Interval(
                  0.2,
                  0.8,
                  curve: Curves.easeOut,
                ).transform(progress);
                return Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    // Appmark route motif drawing itself (§10): teal
                    // start station, sunny station, coral pin.
                    AppmarkRouteMotif(size: 168, progress: motif, tile: true),
                    const SizedBox(height: 18),
                    Opacity(
                      opacity: word,
                      child: Text.rich(
                        TextSpan(
                          children: [
                            const TextSpan(text: 'TRIPS'),
                            const TextSpan(
                              text: 'O',
                              style: TextStyle(color: TripColors.coral),
                            ),
                          ],
                        ),
                        style: GoogleFonts.outfit(
                          fontSize: 40,
                          fontWeight: FontWeight.w800,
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
