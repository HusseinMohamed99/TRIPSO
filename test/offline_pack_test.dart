import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:tripso/model/city_model.dart';
import 'package:tripso/model/place_model.dart';
import 'package:tripso/shared/network/cache_helper.dart';
import 'package:tripso/shared/services/offline_pack.dart';

CityModel _city() => CityModel(
  name: 'Fayoum',
  cId: 'Fayoum',
  image: 'https://example.com/city.jpg',
  history: 'h',
  country: 'Egypt',
  isPopular: false,
);

PlaceModel _place(String name, String image) => PlaceModel(
  name: name,
  history: '',
  timeOfDay: const [],
  image: image,
  location: '',
  tickets: '',
  pId: name,
  isPopular: false,
  address: '',
  rate: '',
);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    await CacheHelper.init();
  });

  group('planner', () {
    test('image urls are unique http(s) only', () {
      final urls = OfflinePackPlanner.imageUrls(_city(), [
        _place('A', 'https://example.com/a.jpg'),
        _place('B', 'https://example.com/a.jpg'),
        _place('C', ''),
        _place('D', 'assets/local.jpg'),
      ]);
      expect(urls, [
        'https://example.com/city.jpg',
        'https://example.com/a.jpg',
      ]);
    });

    test('data saver fetches no images', () {
      expect(
        OfflinePackPlanner.urlsToFetch(['https://x/1.jpg'], dataSaver: true),
        isEmpty,
      );
      expect(
        OfflinePackPlanner.urlsToFetch(['https://x/1.jpg'], dataSaver: false),
        ['https://x/1.jpg'],
      );
    });

    test('formatBytes is honest at each scale', () {
      expect(OfflinePackPlanner.formatBytes(512), '512 B');
      expect(OfflinePackPlanner.formatBytes(2048), '2.0 KB');
      expect(OfflinePackPlanner.formatBytes(3 * 1024 * 1024), '3.0 MB');
    });

    test('encoded data round-trips city and places', () {
      final decoded =
          jsonDecode(
                OfflinePackPlanner.encodeData(_city(), [
                  _place('A', 'https://example.com/a.jpg'),
                ]),
              )
              as Map<String, dynamic>;
      expect((decoded['city'] as Map)['name'], 'Fayoum');
      expect((decoded['places'] as List).length, 1);
    });
  });

  group('pack state honesty', () {
    OfflinePack pack({
      required int downloaded,
      required int total,
      required bool dataSaver,
    }) => OfflinePack(
      cityId: 'Fayoum',
      cityName: 'Fayoum',
      downloadedAt: DateTime(2026, 12, 14),
      placeCount: 2,
      imagesDownloaded: downloaded,
      imagesTotal: total,
      dataBytes: 100,
      imageBytes: 200,
      dataSaver: dataSaver,
      imageFiles: const {},
      dataJson: '{}',
    );

    test('all images = complete, some missing = partial', () {
      expect(
        pack(downloaded: 3, total: 3, dataSaver: false).state,
        OfflinePackState.complete,
      );
      expect(
        pack(downloaded: 1, total: 3, dataSaver: false).state,
        OfflinePackState.partial,
      );
    });

    test('data saver is labelled data-only, never complete', () {
      expect(
        pack(downloaded: 0, total: 3, dataSaver: true).state,
        OfflinePackState.dataOnly,
      );
    });

    test('total size is data + images', () {
      expect(pack(downloaded: 0, total: 0, dataSaver: true).totalBytes, 300);
    });
  });

  group('store + downloader', () {
    test('data-saver download stores data only with real size', () async {
      final downloader = OfflinePackDownloader(
        fetchBytes: (_) async => throw StateError('must not fetch'),
      );
      final pack = await downloader.download(
        _city(),
        [_place('A', 'https://example.com/a.jpg')],
        dataSaver: true,
        now: DateTime(2026, 12, 14),
      );
      expect(pack.state, OfflinePackState.dataOnly);
      expect(pack.imagesDownloaded, 0);
      expect(pack.imagesTotal, 2);
      expect(pack.dataBytes, utf8.encode(pack.dataJson).length);
      expect(OfflinePackStore.packFor('Fayoum')?.cityName, 'Fayoum');
      expect(OfflinePackStore.totalBytes, pack.totalBytes);
    });

    test('delete removes the registry entry', () async {
      await OfflinePackDownloader(
        fetchBytes: (_) async => null,
      ).download(_city(), const [], dataSaver: true);
      expect(OfflinePackStore.packs, hasLength(1));
      await OfflinePackDownloader().deletePack('Fayoum');
      expect(OfflinePackStore.packs, isEmpty);
      expect(OfflinePackStore.totalBytes, 0);
    });

    test('data-saver preference persists', () async {
      expect(OfflinePackStore.dataSaver, isFalse);
      await OfflinePackStore.setDataSaver(true);
      expect(OfflinePackStore.dataSaver, isTrue);
    });

    test('corrupt registry reads as empty, not a crash', () async {
      await CacheHelper.saveData(
        key: 'tripso_offline_packs_v1',
        value: 'not json',
      );
      expect(OfflinePackStore.packs, isEmpty);
    });
  });
}
