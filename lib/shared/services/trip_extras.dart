import 'dart:convert';
import 'dart:io';

import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import 'package:tripso/model/plan_model.dart';
import 'package:tripso/shared/network/cache_helper.dart';

/// Plan export, data-saver preference, and price/hours change
/// detection comparing a cached snapshot with live plan data.
class TripExtras {
  static const _dataSaverKey = 'tripso_data_saver';
  static const _snapshotKey = 'tripso_plan_snapshot';

  static bool get dataSaver =>
      CacheHelper.getData(key: _dataSaverKey) as bool? ?? false;

  static Future<void> setDataSaver(bool value) =>
      CacheHelper.saveData(key: _dataSaverKey, value: value);

  static String planText(String cityName, Map<int, List<PlanModel>> days) {
    final buffer = StringBuffer('My TRIPSO plan: $cityName\n');
    final keys = days.keys.toList()..sort();
    for (final day in keys) {
      buffer.writeln('Day $day:');
      for (final plan in days[day]!) {
        buffer.writeln('- ${plan.planName} (${plan.planTickets})');
      }
    }
    return buffer.toString();
  }

  static Future<void> exportPlanFile(
    String cityName,
    Map<int, List<PlanModel>> days,
  ) async {
    final dir = await getTemporaryDirectory();
    final file = File('${dir.path}/tripso-plan.txt');
    await file.writeAsString(planText(cityName, days));
    await SharePlus.instance.share(
      ShareParams(files: [XFile(file.path)], text: 'My TRIPSO plan'),
    );
  }

  /// Snapshot plan ticket prices/hours; returns human-readable changes
  /// versus the previous snapshot (empty on first snapshot).
  static Future<List<String>> detectChanges(
    Map<int, List<PlanModel>> days,
  ) async {
    final current = <String, String>{};
    for (final plans in days.values) {
      for (final plan in plans) {
        current[plan.planId] =
            '${plan.planTickets}|${plan.planTimeOfDay.join(',')}';
      }
    }
    final raw = CacheHelper.getData(key: _snapshotKey) as String?;
    final changes = <String>[];
    if (raw != null && raw.isNotEmpty) {
      try {
        final previous = Map<String, dynamic>.from(jsonDecode(raw) as Map);
        for (final entry in current.entries) {
          final before = previous[entry.key]?.toString();
          if (before != null && before != entry.value) {
            changes.add(
              'Price or hours changed for a planned place (${entry.key}).',
            );
          }
        }
      } catch (_) {}
    }
    await CacheHelper.saveData(key: _snapshotKey, value: jsonEncode(current));
    return changes;
  }
}
