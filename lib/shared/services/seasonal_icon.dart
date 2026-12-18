import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

/// Applies Hussein's Remote Config seasonal icon variant on Android
/// (activity-alias switch). iOS alternate icons need artwork in the
/// asset catalog — pending his Mac; no-op there for now.
Future<void> applySeasonalIcon(String variant) async {
  if (kIsWeb || defaultTargetPlatform != TargetPlatform.android) return;
  try {
    await const MethodChannel('tripso/seasonal_icon')
        .invokeMethod('setVariant', {'variant': variant});
  } catch (_) {
    // Icon switching must never break startup.
  }
}
