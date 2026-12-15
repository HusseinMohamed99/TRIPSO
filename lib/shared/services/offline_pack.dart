import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;
import 'package:path_provider/path_provider.dart';
import 'package:tripso/model/city_model.dart';
import 'package:tripso/model/place_model.dart';
import 'package:tripso/shared/network/cache_helper.dart';

/// Offline city packs: a city's data (city + places JSON) and, unless
/// data-saver is on, its images downloaded to local files so the city
/// stays readable without a connection.
///
/// Honesty rules: sizes are the real bytes stored, image counts are
/// "downloaded / total", failures make the pack *partial* (never shown
/// as complete), and data-saver packs are labelled data-only.
enum OfflinePackState { complete, partial, dataOnly }

class OfflinePack {
  const OfflinePack({
    required this.cityId,
    required this.cityName,
    required this.downloadedAt,
    required this.placeCount,
    required this.imagesDownloaded,
    required this.imagesTotal,
    required this.dataBytes,
    required this.imageBytes,
    required this.dataSaver,
    required this.imageFiles,
    required this.dataJson,
  });

  final String cityId;
  final String cityName;
  final DateTime downloadedAt;
  final int placeCount;
  final int imagesDownloaded;
  final int imagesTotal;
  final int dataBytes;
  final int imageBytes;

  /// True when downloaded with data-saver on (images intentionally skipped).
  final bool dataSaver;

  /// image URL -> local file path for images actually stored.
  final Map<String, String> imageFiles;

  /// The stored city+places payload, so the pack content is inspectable
  /// and its byte size is real.
  final String dataJson;

  int get totalBytes => dataBytes + imageBytes;

  OfflinePackState get state {
    if (dataSaver) return OfflinePackState.dataOnly;
    if (imagesDownloaded >= imagesTotal) return OfflinePackState.complete;
    return OfflinePackState.partial;
  }

  Map<String, dynamic> toJson() => {
    'cityId': cityId,
    'cityName': cityName,
    'downloadedAt': downloadedAt.toIso8601String(),
    'placeCount': placeCount,
    'imagesDownloaded': imagesDownloaded,
    'imagesTotal': imagesTotal,
    'dataBytes': dataBytes,
    'imageBytes': imageBytes,
    'dataSaver': dataSaver,
    'imageFiles': imageFiles,
    'dataJson': dataJson,
  };

  static OfflinePack? fromJson(Object? raw) {
    if (raw is! Map) return null;
    final downloadedAt = DateTime.tryParse('${raw['downloadedAt'] ?? ''}');
    if (downloadedAt == null) return null;
    int asInt(Object? v) => v is num ? v.toInt() : 0;
    final files = <String, String>{};
    if (raw['imageFiles'] is Map) {
      (raw['imageFiles'] as Map).forEach((k, v) {
        if (k is String && v is String) files[k] = v;
      });
    }
    return OfflinePack(
      cityId: '${raw['cityId'] ?? ''}',
      cityName: '${raw['cityName'] ?? ''}',
      downloadedAt: downloadedAt,
      placeCount: asInt(raw['placeCount']),
      imagesDownloaded: asInt(raw['imagesDownloaded']),
      imagesTotal: asInt(raw['imagesTotal']),
      dataBytes: asInt(raw['dataBytes']),
      imageBytes: asInt(raw['imageBytes']),
      dataSaver: raw['dataSaver'] == true,
      imageFiles: files,
      dataJson: '${raw['dataJson'] ?? ''}',
    );
  }
}

/// Pure pack planning/serialisation, unit-testable without network or disk.
class OfflinePackPlanner {
  OfflinePackPlanner._();

  /// Unique, non-empty http(s) image URLs for a city and its places.
  static List<String> imageUrls(CityModel city, List<PlaceModel> places) {
    final seen = <String>{};
    final urls = <String>[];
    for (final url in [city.image, ...places.map((p) => p.image)]) {
      final trimmed = url.trim();
      if (trimmed.isEmpty) continue;
      if (!trimmed.startsWith('http://') && !trimmed.startsWith('https://')) {
        continue;
      }
      if (seen.add(trimmed)) urls.add(trimmed);
    }
    return urls;
  }

  /// URLs that will actually be fetched. Data-saver fetches none —
  /// the pack is data-only and says so.
  static List<String> urlsToFetch(
    List<String> urls, {
    required bool dataSaver,
  }) => dataSaver ? const [] : urls;

  static String encodeData(CityModel city, List<PlaceModel> places) =>
      jsonEncode({
        'city': city.toFireStore(),
        'places': places.map((p) => p.toFireStore()).toList(),
      });

  static String formatBytes(int bytes) {
    if (bytes < 1024) return '$bytes B';
    if (bytes < 1024 * 1024) return '${(bytes / 1024).toStringAsFixed(1)} KB';
    return '${(bytes / (1024 * 1024)).toStringAsFixed(1)} MB';
  }

  static String safeFolderName(String cityId) {
    final cleaned = cityId.replaceAll(RegExp(r'[^A-Za-z0-9_-]+'), '_');
    return cleaned.isEmpty ? 'city' : cleaned;
  }
}

/// Persisted pack registry + data-saver preference (SharedPreferences).
class OfflinePackStore {
  OfflinePackStore._();

  static const _packsKey = 'tripso_offline_packs_v1';
  static const _dataSaverKey = 'tripso_offline_data_saver';

  static bool get dataSaver {
    try {
      return CacheHelper.getBoolean(key: _dataSaverKey) ?? false;
    } catch (_) {
      return false;
    }
  }

  static Future<void> setDataSaver(bool value) =>
      CacheHelper.putBoolean(key: _dataSaverKey, value: value);

  static Map<String, OfflinePack> _load() {
    try {
      final raw = CacheHelper.getData(key: _packsKey) as String?;
      if (raw == null || raw.isEmpty) return {};
      final decoded = jsonDecode(raw);
      if (decoded is! Map) return {};
      final packs = <String, OfflinePack>{};
      decoded.forEach((key, value) {
        final pack = OfflinePack.fromJson(value);
        if (pack != null && pack.cityId.isNotEmpty) packs[pack.cityId] = pack;
      });
      return packs;
    } catch (_) {
      return {};
    }
  }

  static List<OfflinePack> get packs {
    final list = _load().values.toList()
      ..sort((a, b) => b.downloadedAt.compareTo(a.downloadedAt));
    return list;
  }

  static OfflinePack? packFor(String cityId) => _load()[cityId];

  static int get totalBytes =>
      packs.fold(0, (sum, pack) => sum + pack.totalBytes);

  /// Local file for a downloaded image URL, or null. Used by
  /// AtlasNetworkImage so pack images render with no connection.
  static String? localImagePath(String url) {
    for (final pack in _load().values) {
      final path = pack.imageFiles[url.trim()];
      if (path != null && File(path).existsSync()) return path;
    }
    return null;
  }

  static Future<void> save(OfflinePack pack) async {
    final packs = _load()..[pack.cityId] = pack;
    await CacheHelper.saveData(
      key: _packsKey,
      value: jsonEncode(packs.map((k, v) => MapEntry(k, v.toJson()))),
    );
  }

  /// Removes the registry entry; file deletion is the downloader's job
  /// (it knows the folder), called via [OfflinePackDownloader.deletePack].
  static Future<void> remove(String cityId) async {
    final packs = _load()..remove(cityId);
    await CacheHelper.saveData(
      key: _packsKey,
      value: jsonEncode(packs.map((k, v) => MapEntry(k, v.toJson()))),
    );
  }
}

/// Downloads pack images to app documents and builds the [OfflinePack].
/// The byte fetcher is injectable so tests never touch the network.
class OfflinePackDownloader {
  OfflinePackDownloader({Future<List<int>?> Function(String url)? fetchBytes})
    : _fetchBytes = fetchBytes ?? _httpFetch;

  final Future<List<int>?> Function(String url) _fetchBytes;

  static Future<List<int>?> _httpFetch(String url) async {
    final uri = Uri.tryParse(url);
    if (uri == null || uri.scheme != 'https' || uri.host.isEmpty) return null;
    try {
      final response = await http.get(uri).timeout(const Duration(seconds: 20));
      if (response.statusCode != 200 ||
          response.bodyBytes.isEmpty ||
          response.bodyBytes.length > 15 * 1024 * 1024) {
        return null;
      }
      return response.bodyBytes;
    } catch (_) {
      return null;
    }
  }

  Future<Directory> _packDir(String cityId) async {
    final docs = await getApplicationDocumentsDirectory();
    final dir = Directory(
      '${docs.path}/offline_packs/${OfflinePackPlanner.safeFolderName(cityId)}',
    );
    await dir.create(recursive: true);
    return dir;
  }

  /// Downloads (or refreshes) the pack for [city] with its loaded
  /// [places]. Returns the stored pack; partial image failures are
  /// reflected in the counts, never hidden.
  Future<OfflinePack> download(
    CityModel city,
    List<PlaceModel> places, {
    required bool dataSaver,
    DateTime? now,
  }) async {
    final urls = OfflinePackPlanner.imageUrls(city, places);
    final toFetch = OfflinePackPlanner.urlsToFetch(urls, dataSaver: dataSaver);
    final dataJson = OfflinePackPlanner.encodeData(city, places);
    final imageFiles = <String, String>{};
    var imageBytes = 0;

    if (toFetch.isNotEmpty) {
      final dir = await _packDir(city.cId);
      for (var i = 0; i < toFetch.length; i++) {
        final bytes = await _fetchBytes(toFetch[i]);
        if (bytes == null || bytes.isEmpty) continue;
        final file = File('${dir.path}/img_$i');
        await file.writeAsBytes(bytes, flush: true);
        imageFiles[toFetch[i]] = file.path;
        imageBytes += bytes.length;
      }
    }

    final pack = OfflinePack(
      cityId: city.cId,
      cityName: city.name,
      downloadedAt: now ?? DateTime.now(),
      placeCount: places.length,
      imagesDownloaded: imageFiles.length,
      imagesTotal: urls.length,
      dataBytes: utf8.encode(dataJson).length,
      imageBytes: imageBytes,
      dataSaver: dataSaver,
      imageFiles: imageFiles,
      dataJson: dataJson,
    );
    await OfflinePackStore.save(pack);
    return pack;
  }

  /// Deletes stored image files and the registry entry.
  Future<void> deletePack(String cityId) async {
    try {
      final dir = await _packDir(cityId);
      if (await dir.exists()) await dir.delete(recursive: true);
    } catch (_) {
      // Registry removal below still runs; a missing folder is fine.
    }
    await OfflinePackStore.remove(cityId);
  }
}
