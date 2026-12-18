import 'dart:async';
import 'dart:math';

/// Speed/scale utilities (link 3): retry with exponential backoff +
/// jitter, client pagination, and a stale-request guard. Pure Dart so
/// every rule is unit-tested without a device.
class RetryBackoff {
  RetryBackoff({
    this.maxAttempts = 3,
    this.baseDelay = const Duration(milliseconds: 400),
    this.maxDelay = const Duration(seconds: 8),
    Random? random,
    Future<void> Function(Duration)? sleep,
  }) : _random = random ?? Random(),
       _sleep = sleep ?? Future.delayed;

  final int maxAttempts;
  final Duration baseDelay;
  final Duration maxDelay;
  final Random _random;
  final Future<void> Function(Duration) _sleep;

  Duration delayForAttempt(int attempt) {
    final exponential = baseDelay * (1 << attempt);
    final capped = exponential > maxDelay ? maxDelay : exponential;
    final jitter = Duration(milliseconds: _random.nextInt(150));
    return capped + jitter;
  }

  /// Retries transient failures only; [isTransient] decides. The last
  /// error is rethrown so callers show honest failure states.
  Future<T> run<T>(
    Future<T> Function() operation, {
    bool Function(Object error)? isTransient,
  }) async {
    var attempt = 0;
    while (true) {
      try {
        return await operation();
      } catch (error) {
        attempt++;
        final transient = isTransient?.call(error) ?? true;
        if (!transient || attempt >= maxAttempts) rethrow;
        await _sleep(delayForAttempt(attempt - 1));
      }
    }
  }
}

/// Client-side pagination over an already-fetched list: the UI renders
/// one page at a time (bounded build cost) while data stays complete.
class Paginator<T> {
  Paginator(this.items, {this.pageSize = 20});
  final List<T> items;
  final int pageSize;
  int _pages = 1;

  List<T> get visible => items.take(pageSize * _pages).toList();
  bool get hasMore => pageSize * _pages < items.length;
  int get total => items.length;

  bool loadMore() {
    if (!hasMore) return false;
    _pages++;
    return true;
  }

  void reset() => _pages = 1;
}

/// Cancels stale async work: only the latest token may publish.
class LatestRequest {
  int _current = 0;
  int begin() => ++_current;
  bool isCurrent(int token) => token == _current;
  void cancelAll() => _current++;
}
