import 'dart:async';

/// Coalesces rapid search edits and suppresses an identical consecutive
/// search signature, so typing does not create duplicate work.
class SearchDebouncer {
  SearchDebouncer({this.delay = const Duration(milliseconds: 350)});

  final Duration delay;
  Timer? _timer;
  String? _lastSignature;

  void schedule(String signature, void Function() action) {
    _timer?.cancel();
    if (signature == _lastSignature) return;
    _timer = Timer(delay, () {
      _lastSignature = signature;
      action();
    });
  }

  bool claim(String signature) {
    _timer?.cancel();
    if (signature == _lastSignature) return false;
    _lastSignature = signature;
    return true;
  }

  void reset() {
    _timer?.cancel();
    _lastSignature = null;
  }

  void dispose() => _timer?.cancel();
}
