import 'dart:convert';

import 'package:tripso/shared/network/cache_helper.dart';
import 'package:tripso/shared/services/notification_service.dart';
import 'package:tripso/shared/services/speed_tools.dart';

/// Persisted background transfer jobs (link 5). State survives app
/// kill: a job left `running` by a killed process is shown as
/// interrupted with retry, never silently lost. Progress is visible
/// in-app (listen to [changes]) and in a notification.
enum TransferKind { driveBackup, driveRestore, offlinePack }

enum TransferStatus { queued, running, paused, failed, done }

class TransferJob {
  const TransferJob({
    required this.id,
    required this.kind,
    required this.status,
    required this.percent,
    required this.updatedAtMs,
    this.detail = '',
    this.attempts = 0,
  });

  final String id;
  final TransferKind kind;
  final TransferStatus status;
  final int percent;
  final int updatedAtMs;
  final String detail;
  final int attempts;

  TransferJob copyWith({TransferStatus? status, int? percent, int? attempts}) =>
      TransferJob(
        id: id,
        kind: kind,
        status: status ?? this.status,
        percent: percent ?? this.percent,
        updatedAtMs: DateTime.now().millisecondsSinceEpoch,
        detail: detail,
        attempts: attempts ?? this.attempts,
      );

  Map<String, Object?> toJson() => {
    'id': id,
    'kind': kind.name,
    'status': status.name,
    'percent': percent,
    'updatedAtMs': updatedAtMs,
    'detail': detail,
    'attempts': attempts,
  };

  static TransferJob? fromJson(Map<String, dynamic> json) {
    try {
      return TransferJob(
        id: json['id'] as String,
        kind: TransferKind.values.byName(json['kind'] as String),
        status: TransferStatus.values.byName(json['status'] as String),
        percent: (json['percent'] as num).toInt().clamp(0, 100),
        updatedAtMs: (json['updatedAtMs'] as num).toInt(),
        detail: json['detail'] as String? ?? '',
        attempts: (json['attempts'] as num?)?.toInt() ?? 0,
      );
    } catch (_) {
      return null;
    }
  }
}

class TransferJobs {
  TransferJobs._();
  static final TransferJobs instance = TransferJobs._();
  static const String _key = 'tripso_transfer_jobs';

  List<TransferJob> load() {
    final raw = CacheHelper.getData(key: _key) as String?;
    if (raw == null) return const [];
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! List) return const [];
      return [
        for (final item in decoded)
          if (item is Map)
            ?TransferJob.fromJson(Map<String, dynamic>.from(item)),
      ];
    } catch (_) {
      return const [];
    }
  }

  Future<void> _save(List<TransferJob> jobs) => CacheHelper.saveData(
    key: _key,
    value: jsonEncode([for (final job in jobs) job.toJson()]),
  );

  Future<TransferJob> upsert(TransferJob job) async {
    final jobs = [
      for (final existing in load())
        if (existing.id != job.id) existing,
      job,
    ];
    await _save(jobs);
    return job;
  }

  Future<void> reportProgress(
    String id,
    int percent, {
    required String notificationTitle,
  }) async {
    final job = load().where((j) => j.id == id).firstOrNull;
    if (job == null) return;
    await upsert(
      job.copyWith(status: TransferStatus.running, percent: percent),
    );
    await NotificationService.instance.showTransferProgress(
      title: notificationTitle,
      percent: percent,
    );
  }

  Future<void> finish(String id, {required bool success}) async {
    final job = load().where((j) => j.id == id).firstOrNull;
    if (job == null) return;
    await upsert(
      job.copyWith(
        status: success ? TransferStatus.done : TransferStatus.failed,
        percent: success ? 100 : job.percent,
        attempts: success ? job.attempts : job.attempts + 1,
      ),
    );
    await NotificationService.instance.showTransferProgress(
      title: '',
      percent: null,
    );
  }

  /// Jobs a killed process left mid-flight: honest interrupted state.
  List<TransferJob> interrupted() => [
    for (final job in load())
      if (job.status == TransferStatus.running ||
          job.status == TransferStatus.queued)
        job,
  ];

  /// Retry with backoff around any transfer operation.
  Future<T> runWithRetry<T>(
    String id,
    Future<T> Function() operation, {
    RetryBackoff? backoff,
  }) async {
    final job = load().where((j) => j.id == id).firstOrNull;
    if (job != null) {
      await upsert(job.copyWith(status: TransferStatus.running));
    }
    try {
      final result = await (backoff ?? RetryBackoff()).run(operation);
      await finish(id, success: true);
      return result;
    } catch (_) {
      await finish(id, success: false);
      rethrow;
    }
  }
}
