import 'package:flutter/material.dart';
import 'package:tripso/shared/localization/app_locale.dart';
import 'package:tripso/shared/services/app_gate.dart';
import 'package:url_launcher/url_launcher.dart';

/// «المسار» (The Route) identity tokens from DESIGN.md, used by the
/// Stage 1 trust surfaces (update / maintenance). The rest of the app
/// keeps its current theme until the Stage 3 screen revamp.
class RouteTokens {
  RouteTokens._();

  static const mist = Color(0xFFEEF3FF);
  static const surface = Color(0xFFFFFFFF);
  static const ink = Color(0xFF0B1E3A);
  static const inkSoft = Color(0xFF43597A);
  static const cobalt = Color(0xFF2456E6);
  static const cobaltDeep = Color(0xFF173A9E);
  static const coral = Color(0xFFFF5A3C);
  static const sunny = Color(0xFFFFB020);
  static const teal = Color(0xFF00A896);
  static const line = Color(0xFFD8E2F5);
  static const night = Color(0xFF071426);
  static const nightSurface = Color(0xFF0E2242);
  static const nightLine = Color(0xFF1E3A66);
  static const paperText = Color(0xFFEDF3FF);
  static const paperSoft = Color(0xFF9FB4D8);
}

/// Dotted route with station dots — the identity motif, drawn (not an
/// image) so it works offline and mirrors never: geography/route art
/// keeps its physical direction in both languages (DESIGN.md §8).
class RouteMotif extends StatelessWidget {
  const RouteMotif({super.key, this.height = 72});

  final double height;

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    return SizedBox(
      height: height,
      width: double.infinity,
      child: CustomPaint(
        painter: _RoutePainter(dark: dark),
        size: Size.infinite,
      ),
    );
  }
}

class _RoutePainter extends CustomPainter {
  const _RoutePainter({required this.dark});

  final bool dark;

  @override
  void paint(Canvas canvas, Size size) {
    final y = size.height * 0.62;
    final startX = size.width * 0.08;
    final endX = size.width * 0.92;
    final dotPaint = Paint()..color = RouteTokens.cobalt;
    // Dotted route line.
    const dotRadius = 3.0;
    const gap = 14.0;
    for (var x = startX; x <= endX; x += gap) {
      final t = (x - startX) / (endX - startX);
      final lift = -28 * (1 - (2 * t - 1) * (2 * t - 1));
      canvas.drawCircle(Offset(x, y + lift), dotRadius, dotPaint);
    }
    void station(double t, Color fill) {
      final x = startX + (endX - startX) * t;
      final lift = -28 * (1 - (2 * t - 1) * (2 * t - 1));
      final center = Offset(x, y + lift);
      canvas.drawCircle(
        center,
        11,
        Paint()..color = dark ? RouteTokens.nightSurface : RouteTokens.surface,
      );
      canvas.drawCircle(
        center,
        11,
        Paint()
          ..color = RouteTokens.cobalt
          ..style = PaintingStyle.stroke
          ..strokeWidth = 3,
      );
      canvas.drawCircle(center, 5.5, Paint()..color = fill);
    }

    station(0, RouteTokens.teal);
    station(0.5, RouteTokens.sunny);
    station(1, RouteTokens.coral);
  }

  @override
  bool shouldRepaint(_RoutePainter oldDelegate) => oldDelegate.dark != dark;
}

class _GateScaffold extends StatelessWidget {
  const _GateScaffold({required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    return Scaffold(
      backgroundColor: dark ? RouteTokens.night : RouteTokens.mist,
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: Container(
                padding: const EdgeInsets.fromLTRB(24, 28, 24, 24),
                decoration: BoxDecoration(
                  color: dark ? RouteTokens.nightSurface : RouteTokens.surface,
                  borderRadius: BorderRadius.circular(28),
                  border: Border.all(
                    color: dark ? RouteTokens.nightLine : RouteTokens.line,
                    width: 1.5,
                  ),
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: children,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

TextStyle _titleStyle(BuildContext context) {
  final dark = Theme.of(context).brightness == Brightness.dark;
  return TextStyle(
    fontSize: 26,
    fontWeight: FontWeight.w800,
    height: 1.15,
    color: dark ? RouteTokens.paperText : RouteTokens.ink,
  );
}

TextStyle _bodyStyle(BuildContext context) {
  final dark = Theme.of(context).brightness == Brightness.dark;
  return TextStyle(
    fontSize: 16,
    height: 1.6,
    color: dark ? RouteTokens.paperSoft : RouteTokens.inkSoft,
  );
}

Future<void> _openUpdate(String url) async {
  final uri = Uri.tryParse(url);
  if (uri == null) return;
  await launchUrl(uri, mode: LaunchMode.externalApplication);
}

Widget _updateButton(BuildContext context, String url) {
  return FilledButton(
    onPressed: () => _openUpdate(url),
    style: FilledButton.styleFrom(
      backgroundColor: RouteTokens.cobalt,
      foregroundColor: Colors.white,
      minimumSize: const Size.fromHeight(52),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(999)),
      textStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
    ),
    child: Text(context.tr('update_now')),
  );
}

/// Blocking, respectful forced-update screen (below min supported
/// version). No dismiss: the old version may be broken (e.g. 2.6.1
/// search), so the only way forward is the official update link.
class ForcedUpdateScreen extends StatelessWidget {
  const ForcedUpdateScreen({super.key, required this.updateUrl});

  final String updateUrl;

  @override
  Widget build(BuildContext context) {
    return _GateScaffold(
      children: [
        const RouteMotif(),
        const SizedBox(height: 20),
        Text(
          context.tr('update_forced_title'),
          textAlign: TextAlign.center,
          style: _titleStyle(context),
        ),
        const SizedBox(height: 12),
        Text(
          context.tr('update_forced_body'),
          textAlign: TextAlign.center,
          style: _bodyStyle(context),
        ),
        const SizedBox(height: 8),
        Text(
          context.tr('update_your_version', {'version': appVersion}),
          textAlign: TextAlign.center,
          style: _bodyStyle(context).copyWith(fontSize: 13),
        ),
        const SizedBox(height: 24),
        _updateButton(context, updateUrl),
      ],
    );
  }
}

/// Maintenance screen: localized default copy, plus Hussein's message
/// and expected-back time from Remote Config when he provides them.
class MaintenanceGateScreen extends StatelessWidget {
  const MaintenanceGateScreen({
    super.key,
    this.message = '',
    this.until,
    this.onRetry,
  });

  final String message;
  final DateTime? until;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    final locale = Localizations.maybeLocaleOf(context);
    final untilText = until == null
        ? null
        : '${until!.toLocal().year}-${until!.toLocal().month.toString().padLeft(2, '0')}-${until!.toLocal().day.toString().padLeft(2, '0')} '
              '${until!.toLocal().hour.toString().padLeft(2, '0')}:${until!.toLocal().minute.toString().padLeft(2, '0')}';
    return _GateScaffold(
      children: [
        const RouteMotif(),
        const SizedBox(height: 20),
        Text(
          context.tr('maintenance_title'),
          textAlign: TextAlign.center,
          style: _titleStyle(context),
        ),
        const SizedBox(height: 12),
        Text(
          message.trim().isNotEmpty
              ? message.trim()
              : context.tr('maintenance_body'),
          textAlign: TextAlign.center,
          style: _bodyStyle(context),
        ),
        if (untilText != null) ...[
          const SizedBox(height: 8),
          Text(
            context.tr('maintenance_until', {'time': untilText}),
            textAlign: TextAlign.center,
            style: _bodyStyle(context)
                .copyWith(fontWeight: FontWeight.w700, fontSize: 15),
          ),
        ],
        if (onRetry != null) ...[
          const SizedBox(height: 24),
          OutlinedButton(
            onPressed: onRetry,
            style: OutlinedButton.styleFrom(
              foregroundColor: RouteTokens.cobalt,
              side: const BorderSide(color: RouteTokens.cobalt, width: 1.5),
              minimumSize: const Size.fromHeight(52),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(999),
              ),
              textStyle: const TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w700,
              ),
            ),
            child: Text(context.tr('maintenance_retry')),
          ),
        ],
        // Keep locale referenced for future date formatting parity.
        if (locale == null) const SizedBox.shrink(),
      ],
    );
  }
}

/// Dismissible optional-update prompt. [onLater] snoozes it.
Future<void> showOptionalUpdatePrompt(
  BuildContext context, {
  required String updateUrl,
  required VoidCallback onLater,
}) {
  final dark = Theme.of(context).brightness == Brightness.dark;
  return showDialog<void>(
    context: context,
    builder: (dialogContext) => AlertDialog(
      backgroundColor: dark ? RouteTokens.nightSurface : RouteTokens.surface,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28)),
      title: Text(
        dialogContext.tr('update_optional_title'),
        style: _titleStyle(dialogContext).copyWith(fontSize: 22),
      ),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const RouteMotif(height: 56),
          const SizedBox(height: 12),
          Text(
            dialogContext.tr('update_optional_body'),
            style: _bodyStyle(dialogContext),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () {
            onLater();
            Navigator.of(dialogContext).pop();
          },
          style: TextButton.styleFrom(
            foregroundColor: dark ? RouteTokens.paperSoft : RouteTokens.inkSoft,
            minimumSize: const Size(88, 48),
          ),
          child: Text(dialogContext.tr('update_later')),
        ),
        FilledButton(
          onPressed: () {
            Navigator.of(dialogContext).pop();
            _openUpdate(updateUrl);
          },
          style: FilledButton.styleFrom(
            backgroundColor: RouteTokens.cobalt,
            foregroundColor: Colors.white,
            minimumSize: const Size(120, 48),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(999),
            ),
          ),
          child: Text(dialogContext.tr('update_now')),
        ),
      ],
    ),
  );
}
