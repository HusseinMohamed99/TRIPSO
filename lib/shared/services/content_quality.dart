import 'dart:async';
import 'dart:collection';
import 'dart:io' show HttpDate, SocketException;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:cached_network_image/cached_network_image.dart';
import 'package:http/http.dart' as http;
import 'package:tripso/shared/services/verified_image_failures.dart';

/// Schema checks run before strict Firestore model constructors.
class ContentQuality {
  static bool text(Object? value) => value is String && value.trim().isNotEmpty;

  static List<String> issues(Map<String, dynamic> data, {required bool city}) {
    final required = city
        ? ['name', 'image']
        : ['name', 'history', 'location', 'image'];
    final result = [
      for (final field in required)
        if (!text(data[field])) field,
    ];
    final uri = data['image'] is String
        ? Uri.tryParse(data['image'].trim())
        : null;
    if (uri == null ||
        !['http', 'https'].contains(uri.scheme) ||
        uri.host.isEmpty) {
      if (!result.contains('image')) {
        result.add('image');
      }
    }
    return result;
  }
}

/// URL checks are shared, bounded, and respect a provider's Retry-After.
/// Cached photos remain usable offline. Only definitive failures reject content;
/// rate limits and other inconclusive failures remain eligible for image loading.
class ImageAvailability {
  ImageAvailability({
    http.Client? client,
    Future<bool> Function(String)? cachedImageAvailable,
  }) : _client = client ?? http.Client(),
       _cachedImageAvailable = cachedImageAvailable ?? _cachedImage;
  final Future<bool> Function(String) _cachedImageAvailable;

  static Future<bool> _cachedImage(String url) async {
    final cached = await CachedNetworkImageProvider.defaultCacheManager
        .getFileFromCache(url);
    if (cached == null ||
        !DateTime.now().isBefore(cached.validTill) ||
        !await cached.file.exists() ||
        await cached.file.length() == 0) {
      return false;
    }
    return validateImageBytes(await cached.file.readAsBytes());
  }

  /// Decodes [bytes] at 1x1 to prove they are a real image.
  /// Both dimensions are required: targetWidth alone makes Flutter compute
  /// a 1x0 decode size for landscape images, which aborts natively.
  static Future<bool> validateImageBytes(Uint8List bytes) async {
    final codec = await ui.instantiateImageCodec(
      bytes,
      targetWidth: 1,
      targetHeight: 1,
    );
    try {
      final frame = await codec.getNextFrame();
      frame.image.dispose();
      return true;
    } finally {
      codec.dispose();
    }
  }

  static final shared = ImageAvailability();
  final http.Client _client;
  final _checks = <String, Future<bool>>{};
  final _expires = <String, DateTime>{};
  final _hostQueues = <String, Future<void>>{};
  final _retryAfter = <String, DateTime>{};
  int _active = 0;
  final _waiting = Queue<Completer<void>>();

  Future<void> _acquire() async {
    if (_active < 4) {
      _active++;
      return;
    }
    final ready = Completer<void>();
    _waiting.add(ready);
    await ready.future;
  }

  void _release() {
    if (_waiting.isNotEmpty) {
      _waiting.removeFirst().complete();
    } else {
      _active--;
    }
  }

  Future<bool> check(String value) {
    final url = value.trim();
    // A transient response must not erase a reverified definitive failure.
    // These are exact URLs, never host-wide or category/rating exclusions.
    if (verifiedUnavailableImageUrls.contains(url)) {
      return Future<bool>.value(false);
    }
    final existing = _checks[url];
    if (existing != null && DateTime.now().isBefore(_expires[url]!)) {
      return existing;
    }
    _expires[url] = DateTime.now().add(const Duration(minutes: 15));
    final pending = _check(url).then((ok) {
      _expires[url] = DateTime.now().add(
        ok ? const Duration(minutes: 15) : const Duration(seconds: 10),
      );
      return ok;
    });
    _checks[url] = pending;
    return pending;
  }

  Future<bool> _check(String url) async {
    final uri = Uri.tryParse(url);
    if (uri == null ||
        !['http', 'https'].contains(uri.scheme) ||
        uri.host.isEmpty) {
      return false;
    }
    try {
      if (await _cachedImageAvailable(url)) {
        return true;
      }
    } catch (_) {
      // A missing/unavailable disk cache must not prevent a network check.
    }
    final previous = _hostQueues[uri.host] ?? Future<void>.value();
    final finished = Completer<void>();
    _hostQueues[uri.host] = finished.future;
    await previous;
    var acquired = false;
    try {
      if (DateTime.now().isBefore(_retryAfter[uri.host] ?? DateTime(1970))) {
        return true;
      }
      await _acquire();
      acquired = true;
      final response = await _client
          .send(http.Request('GET', uri))
          .timeout(const Duration(seconds: 10));
      final type = (response.headers['content-type'] ?? '').toLowerCase();
      final definitiveFailure =
          response.statusCode == 404 ||
          response.statusCode == 410 ||
          (response.statusCode == 200 &&
              (response.contentLength == 0 ||
                  (type.isNotEmpty &&
                      !type.startsWith('image/') &&
                      !type.startsWith('application/octet-stream') &&
                      !type.startsWith('binary/octet-stream'))));
      if (response.statusCode == 429 || response.statusCode == 503) {
        final raw = response.headers['retry-after'];
        final seconds = int.tryParse(raw ?? '');
        DateTime? date;
        if (seconds == null && raw != null) {
          try {
            date = HttpDate.parse(raw);
          } catch (_) {}
        }
        _retryAfter[uri.host] =
            date ?? DateTime.now().add(Duration(seconds: seconds ?? 60));
      }
      await response.stream.listen((_) {}).cancel();
      // Prevent a large catalogue from bursting requests at one photo host.
      await Future<void>.delayed(const Duration(milliseconds: 750));
      return !definitiveFailure;
    } catch (error) {
      // Access denial, rate limits, timeouts and TLS failures do not prove a
      // photo is dead. Only an identifiable DNS failure excludes the record.
      final message = error.toString().toLowerCase();
      final dnsFailure =
          (error is SocketException || error is http.ClientException) &&
          [
            'failed host lookup',
            'name or service not known',
            'nodename nor servname',
          ].any(message.contains);
      return !dnsFailure;
    } finally {
      if (acquired) {
        _release();
      }
      finished.complete();
    }
  }
}

class ContentFilter {
  ContentFilter({Future<bool> Function(String)? imageAvailable})
    : _imageAvailable = imageAvailable ?? ImageAvailability.shared.check;
  final Future<bool> Function(String) _imageAvailable;

  Future<bool> accepts(Map<String, dynamic>? data, {required bool city}) async {
    if (data == null || ContentQuality.issues(data, city: city).isNotEmpty) {
      return false;
    }
    try {
      return await _imageAvailable((data['image'] as String).trim());
    } catch (_) {
      return true;
    }
  }
}
