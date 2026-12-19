import 'dart:async';
import 'dart:io';

import 'package:tripso/shared/localization/app_locale.dart';
import 'package:tripso/shared/services/catalog_cleanup.dart';
import 'package:tripso/shared/services/passkey_service.dart';
import 'package:tripso/shared/services/egypt_expansion_catalog.dart';
import 'package:tripso/shared/services/image_rights.dart';
import 'package:tripso/shared/services/content_quality.dart';
import 'package:tripso/shared/services/guest_data.dart';
import 'package:tripso/shared/services/notification_service.dart';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_storage/firebase_storage.dart' as firebase_storage;
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tripso/shared/services/arabic_content.dart';
import 'package:image_cropper/image_cropper.dart';
import 'package:image_picker/image_picker.dart';
import 'package:tripso/mobile/screens/home/home_screen.dart';
import 'package:tripso/mobile/screens/plans/my_plans.dart';
import 'package:tripso/mobile/screens/profile/my_profile.dart';
import 'package:tripso/mobile/screens/search/search_screen.dart';
import 'package:tripso/mobile/screens/wishlist/wishlist.dart';
import 'package:tripso/model/best_plan_model.dart';
import 'package:tripso/model/city_model.dart';
import 'package:tripso/model/place_model.dart';
import 'package:tripso/model/plan_model.dart';
import 'package:tripso/model/trip_budget.dart';
import 'package:tripso/model/user_model.dart';
import 'package:tripso/model/wishlist_model.dart';
import 'package:tripso/shared/components/show_toast.dart';
import 'package:tripso/shared/constants/constants.dart';
import 'package:tripso/shared/cubit/tripsoCubit/tripso_state.dart';
import 'package:tripso/shared/network/cache_helper.dart';

/// Riverpod replacement for the old `TripsoCubit`.
///
/// The state classes ([TripsoStates] and subclasses), every public field
/// and every method name/behavior are preserved one-for-one; only the
/// publication mechanism changed. Where the cubit called `emit(state)`,
/// this notifier calls [publish], which assigns a fresh state instance —
/// the state classes have no `==` override, so listeners are notified on
/// every publication exactly as they were for every emission. Mutable
/// fields (loaded cities/places/plans, selection, loading flags) still
/// live on the notifier and are read by widgets after each state change,
/// as they were read from the cubit.
///
/// Lifetime matches the old root `BlocProvider`: [tripsoProvider] is
/// app-scoped (not auto-dispose), created once in `main()` where the
/// initial `getUserData()`/`getCityData()` cascade also runs.
class TripsoNotifier extends Notifier<TripsoStates> {
  TripsoNotifier({
    FirebaseFirestore? firestore,
    String? Function()? authenticatedUid,
    ContentFilter? contentFilter,
  }) : _contentFilter = contentFilter ?? ContentFilter(),
       _ownerFirestore = firestore,
       _authenticatedUid =
           authenticatedUid ?? (() => FirebaseAuth.instance.currentUser?.uid);

  bool _disposed = false;

  @override
  TripsoStates build() {
    ref.onDispose(() {
      _disposed = true;
      // Live Firestore listeners, cancelled on dispose so they don't leak
      // (the old cubit's `close()`).
      _placesSubscription?.cancel();
      _wishListSubscription?.cancel();
      _plansSubscription?.cancel();
      _bestPlanSubscription?.cancel();
    });
    return TripsoInitialState();
  }

  /// Publishes [next] as the current state, notifying listeners.
  ///
  /// Equivalent of the old cubit's `emit`: callers set the mutable fields
  /// first, then publish the state that describes the change.
  @protected
  void publish(TripsoStates next) {
    state = next;
  }

  final ContentFilter _contentFilter;
  int _citiesRequest = 0;
  DateTime? _citiesLoadedAt;
  Future<void>? _citiesInFlight;

  /// Catalogue cache TTL: the cities collection is public, slow-changing
  /// content. Re-reading it on every Explore tab tap multiplies
  /// Firestore reads per user for no benefit; within the TTL the
  /// in-memory copy (backed by Firestore's own offline cache) serves.
  static const Duration citiesCacheTtl = Duration(minutes: 10);
  int _placesRequest = 0;
  int _placesRevision = 0;
  String? unavailablePlaceName;

  Future<List<QueryDocumentSnapshot<Map<String, dynamic>>>> _completeDocuments(
    List<QueryDocumentSnapshot<Map<String, dynamic>>> docs, {
    required bool city,
  }) async {
    final accepted = await Future.wait(
      docs.map((doc) => _contentFilter.accepts(doc.data(), city: city)),
    );
    return [
      for (var i = 0; i < docs.length; i++)
        if (accepted[i]) docs[i],
    ];
  }

  Future<String?> _savedEntryIssue(
    Map<String, dynamic> data,
    String prefix,
  ) async {
    final cityId = data['${prefix}CityID'];
    final placeId = data['${prefix}Id'];
    if (cityId is! String ||
        cityId.trim().isEmpty ||
        placeId is! String ||
        placeId.trim().isEmpty) {
      return trStatic('place_unavailable');
    }
    try {
      final city = await _ownerStore.collection('cities').doc(cityId).get();
      if (!await _contentFilter.accepts(city.data(), city: true)) {
        return trStatic('destination_unavailable');
      }
      final place = await _ownerStore
          .collection('cities')
          .doc(cityId)
          .collection('places')
          .doc(placeId)
          .get();
      final current = place.data();
      if (!await _contentFilter.accepts(current, city: false)) {
        return trStatic('place_unavailable');
      }
      final saved = <String, dynamic>{
        'category': current!['category'],
        'pId': placeId,
        for (final field in [
          'name',
          'image',
          'history',
          'location',
          'address',
          'tickets',
          'rate',
          'timeOfDay',
          'isPopular',
        ])
          field: data['$prefix${field[0].toUpperCase()}${field.substring(1)}'],
      };
      if (ContentQuality.issues(saved, city: false).isNotEmpty) {
        return trStatic('saved_details_unavailable');
      }
      return null;
    } catch (_) {
      return trStatic('place_unavailable');
    }
  }

  final FirebaseFirestore? _ownerFirestore;
  final String? Function() _authenticatedUid;
  FirebaseFirestore get _ownerStore =>
      _ownerFirestore ?? FirebaseFirestore.instance;
  String? get _planUid {
    final uid = uId;
    return uid == null || uid.trim().isEmpty ? null : uid;
  }

  bool plansLoading = false;
  String? plansError;
  String? wishListError;

  void _planReadFailed(Object error) {
    if (_disposed) {
      return;
    }
    plansLoading = false;
    plansError = error.toString();
    allPlan = [];
    allDaysPlans = {};
    currentTripStartDate = null;
    publish(LoadAllPlanDaysErrorState(plansError!));
  }

  Future<void> retryPlanLoading() async {
    await getMyAllPlan(cityModel?.cId, _planUid, 1);
    await loadAllPlanDays();
  }

  // Live Firestore listeners, cancelled in build()'s onDispose callback
  // so they don't leak.
  StreamSubscription? _placesSubscription;
  StreamSubscription? _wishListSubscription;
  StreamSubscription? _plansSubscription;
  StreamSubscription? _bestPlanSubscription;

  int currentIndex = 0;
  List<Widget> screens = [
    const HomeFeed(),
    const MyPlansScreen(),
    const SearchScreen(),
    const WishListScreen(),
    const MyProfileScreen(),
  ];

  List<String> titles = ['Explore', 'Plan', 'Search', 'Wishlist', 'Profile'];

  void changeIndex(int index) {
    // Null-safe: if no city/user is loaded yet, just switch the tab and
    // skip the data calls (the old code crashed on null city/user here).
    final String? cId = cityModel?.cId;
    final String? userId = userModel?.uId;
    if (index == 0) {
      getUserData();
      getCityData();
      if (cId != null) {
        getDataPlaces(cId);
        getDataForCity(cId);
        getAllBestPlan(cId);
      }
    }
    if (index == 1) {
      if (cId != null) {
        getDataPlaces(cId);
        getDataForCity(cId);
        getAllBestPlan(cId);
        getMyAllPlan(cId, userId, 1);
      }
    }
    if (index == 3) {
      if (cId != null) {
        getDataPlaces(cId);
        getDataForCity(cId);
        getAllBestPlan(cId);
      }
      // Wishlist shows every saved place, not only the loaded city's:
      // filtering by cId hid restored/other-city saves on cold launch
      // (final trial: Abu Simbel invisible until its city was opened).
      getWishListData(null, userId);
    }
    if (index == 4) getUserData();
    // Assigned before publishing (the cubit published first and relied on
    // its async stream): Riverpod listeners run synchronously, so they
    // must already observe the new index. Builders saw the new index
    // either way.
    currentIndex = index;
    publish(ChangeBottomNavBarState());
  }

  UserModel? userModel;

  void getUserData() {
    final currentUser = FirebaseAuth.instance.currentUser;
    if (currentUser == null) {
      userModel = null;
      if (kDebugMode) {
        debugPrint('Firestore users read skipped: signed out');
      }
      publish(GetUserDataSuccessState());
      return;
    }
    publish(GetUserDataLoadingState());
    FirebaseFirestore.instance
        .collection('users')
        .doc(currentUser.uid)
        .get()
        .then((value) {
          final data = value.data();
          userModel = data == null ? null : UserModel.fromFireStore(data);
          publish(GetUserDataSuccessState());
        })
        .catchError((error) {
          debugPrint(error.toString());
          publish(GetUserDataErrorState(error.toString()));
        });
  }

  void changeUserPassword({required String password}) {
    publish(ChangeUserPasswordLoadingState());
    FirebaseAuth.instance.currentUser
        ?.updatePassword(password)
        .then((value) {
          showToast(
            state: ToastStates.success,
            text: trStatic('change_successful'),
          );
          publish(ChangeUserPasswordSuccessState());
          getUserData();
        })
        .catchError((error) {
          showToast(
            state: ToastStates.error,
            text: trStatic('relogin_change_password'),
          );
          publish(ChangeUserPasswordErrorState(error.toString()));
          debugPrint(error.toString());
        });
  }

  IconData suffix = Icons.visibility_outlined;
  bool isPassword = true;

  void showPassword() {
    isPassword = !isPassword;
    suffix = isPassword
        ? Icons.visibility_outlined
        : Icons.visibility_off_outlined;

    publish(ShowPasswordState());
  }

  CityModel? cityModel;

  void getDataForCity(String? cId) async {
    if (cId == null || cId.trim().isEmpty) {
      return;
    }
    publish(GetCityDataLoadingState());
    final staticCity = EgyptExpansionCatalog.cities()
        .where((item) => item.cId == cId)
        .firstOrNull;
    if (staticCity != null) {
      cityModel = staticCity;
      publish(GetCityDataSuccessState());
      return;
    }
    try {
      final doc = await _ownerStore.collection('cities').doc(cId).get();
      final data = doc.data();
      final accepted = await _contentFilter.accepts(data, city: true);
      if (_disposed) {
        return;
      }
      cityModel = accepted
          ? CityModel.fromFireStore(data!, documentId: doc.id)
          : null;
      publish(
        accepted
            ? GetCityDataSuccessState()
            : GetCityDataErrorState(trStatic('destination_unavailable')),
      );
    } catch (error) {
      if (_disposed) {
        return;
      }
      cityModel = null;
      publish(GetCityDataErrorState(error.toString()));
    }
  }

  /// Resolves a deep-link city without trusting the link payload: the
  /// record still has to exist in the static catalog or pass the same
  /// content filter as every other destination.
  Future<CityModel?> resolveDeepLinkCity(String cityId) async {
    final id = cityId.trim();
    if (id.isEmpty) return null;
    for (final item in city) {
      if (item.cId == id) {
        cityModel = item;
        getDataPlaces(id);
        getAllBestPlan(id);
        return item;
      }
    }
    final staticCity = EgyptExpansionCatalog.cities()
        .where((item) => item.cId == id)
        .firstOrNull;
    if (staticCity != null) {
      cityModel = staticCity;
      getDataPlaces(id);
      getAllBestPlan(id);
      return staticCity;
    }
    try {
      final doc = await _ownerStore.collection('cities').doc(id).get();
      final data = doc.data();
      if (!await _contentFilter.accepts(data, city: true) || _disposed) {
        return null;
      }
      final resolved = CityModel.fromFireStore(data!, documentId: doc.id);
      cityModel = resolved;
      getDataPlaces(id);
      getAllBestPlan(id);
      publish(GetCityDataSuccessState());
      return resolved;
    } catch (_) {
      return null;
    }
  }

  /// Resolves a deep-link place inside its city, again through the
  /// static catalog or the normal content filter.
  Future<PlaceModel?> resolveDeepLinkPlace({
    required String cityId,
    required String placeId,
  }) async {
    final cityKey = cityId.trim();
    final placeKey = placeId.trim();
    if (cityKey.isEmpty || placeKey.isEmpty) return null;
    final staticPlaces = EgyptExpansionCatalog.placesByCity()[cityKey];
    if (staticPlaces != null) {
      for (final item in staticPlaces) {
        if (item.pId == placeKey) {
          placeModel = item;
          return item;
        }
      }
      return null;
    }
    if (placesCityId == cityKey) {
      for (final item in place) {
        if (item.pId == placeKey) {
          placeModel = item;
          return item;
        }
      }
    }
    try {
      final doc = await _ownerStore
          .collection('cities')
          .doc(cityKey)
          .collection('places')
          .doc(placeKey)
          .get();
      final data = doc.data();
      if (!await _contentFilter.accepts(data, city: false) || _disposed) {
        return null;
      }
      final resolved = PlaceModel.fromFireStore(data!, documentId: doc.id);
      final override = ImageRights.overrideFor(cityKey, resolved.name);
      if (override != null) resolved.image = override;
      placeModel = resolved;
      publish(GetPlaceDataSuccessState());
      return resolved;
    } catch (_) {
      return null;
    }
  }

  List<CityModel> city = [];
  List<String> cId = [];

  Future<void> getCityData({bool forceRefresh = false}) async {
    if (!forceRefresh && city.isNotEmpty && _citiesLoadedAt != null) {
      if (DateTime.now().difference(_citiesLoadedAt!) < citiesCacheTtl) {
        publish(GetCityDataSuccessState());
        return;
      }
    }
    // Dedupe concurrent callers (startup cascade + tab tap) into one read.
    final inFlight = _citiesInFlight;
    if (inFlight != null && !forceRefresh) return inFlight;
    final future = _loadCityData();
    _citiesInFlight = future;
    try {
      await future;
    } finally {
      if (identical(_citiesInFlight, future)) _citiesInFlight = null;
    }
  }

  Future<void> _loadCityData() async {
    final request = ++_citiesRequest;
    debugPrint('Firestore cities read started (timeout=15s)');
    publish(GetCityDataLoadingState());
    try {
      final value = await _ownerStore
          .collection('cities')
          .get()
          .timeout(const Duration(seconds: 15));
      if (_disposed || request != _citiesRequest) {
        return;
      }
      city = [];
      cId = [];
      final accepted = <int, QueryDocumentSnapshot<Map<String, dynamic>>>{};
      await Future.wait(
        value.docs.asMap().entries.map((entry) async {
          if (!await _contentFilter.accepts(entry.value.data(), city: true)) {
            return;
          }
          if (_disposed || request != _citiesRequest) {
            return;
          }
          accepted[entry.key] = entry.value;
          final ordered = accepted.keys.toList()..sort();
          city = [
            for (final i in ordered)
              CityModel.fromFireStore(
                accepted[i]!.data(),
                documentId: accepted[i]!.id,
              ),
          ];
          cId = [for (final i in ordered) accepted[i]!.id];
          // Publish only validated records; slow hosts cannot hold back healthy cities.
          publish(GetCityDataSuccessState());
        }),
      );
      if (_disposed || request != _citiesRequest) {
        return;
      }
      if (cityModel != null &&
          !city.any((item) => item.cId == cityModel!.cId)) {
        cityModel = null;
        place = [];
        popularPlace = [];
        searchResults = [];
      }
      debugPrint(
        'Firestore cities accepted: ${city.length} of ${value.docs.length}',
      );
      for (final extra in EgyptExpansionCatalog.cities()) {
        if (!city.any((item) => item.cId == extra.cId)) {
          city.add(extra);
          cId.add(extra.cId);
        }
      }
      _deriveCitySubsets();
      if (city.isNotEmpty) _citiesLoadedAt = DateTime.now();
      publish(
        city.isEmpty && value.docs.isNotEmpty
            ? GetCityDataErrorState(trStatic('no_complete_destinations'))
            : GetCityDataSuccessState(),
      );
    } catch (error) {
      if (!_disposed && request == _citiesRequest) {
        publish(GetCityDataErrorState(error.toString()));
      }
    }
  }

  List<CityModel> cityEG = [];
  List<String> cIdEG = [];

  // Derived client-side from the single cities fetch — no extra reads.
  Future<void> getEGData() async => _deriveCitySubsets();

  List<CityModel> cityIT = [];
  List<String> cIdIT = [];

  // Derived client-side from the single cities fetch — no extra reads.
  Future<void> getITData() async => _deriveCitySubsets();

  List<CityModel> cityFR = [];
  List<String> cIdFR = [];

  // Derived client-side from the single cities fetch — no extra reads.
  Future<void> getFRData() async => _deriveCitySubsets();

  List<CityModel> cityPopular = [];
  List<String> cIdPopular = [];

  Future<void> getPopularData() async => _deriveCitySubsets();

  void _deriveCitySubsets() {
    List<CityModel> byCountry(String country) =>
        city.where((c) => c.country == country).toList();
    cityEG = byCountry('Egypt');
    cIdEG = cityEG.map((c) => c.cId).toList();
    cityIT = byCountry('Italy');
    cIdIT = cityIT.map((c) => c.cId).toList();
    cityFR = byCountry('France');
    cIdFR = cityFR.map((c) => c.cId).toList();
    cityUAE = byCountry('UAE');
    cIdUAE = cityUAE.map((c) => c.cId).toList();
    cityPopular = city.where((c) => c.isPopular).toList();
    cIdPopular = cityPopular.map((c) => c.cId).toList();
  }

  List<CityModel> cityUAE = [];
  List<String> cIdUAE = [];

  // Derived client-side from the single cities fetch — no extra reads.
  Future<void> getUAEData() async => _deriveCitySubsets();

  PlaceModel? placeModel;

  void getDataForPlace({String? cId, String? pId}) {
    if (cId == null || pId == null) {
      return;
    }
    getDataPlace(cId, pId);
  }

  void getDataPlace(String? cId, String? pId) async {
    if (cId == null || pId == null) {
      return;
    }
    placeModel = null;
    publish(GetPlaceDataLoadingState());
    try {
      final doc = await _ownerStore
          .collection('cities')
          .doc(cId)
          .collection('places')
          .doc(pId)
          .get();
      final data = doc.data();
      final accepted = await _contentFilter.accepts(data, city: false);
      if (_disposed) {
        return;
      }
      if (!accepted) {
        unavailablePlaceName = data?['name'] is String
            ? data!['name'] as String
            : pId;
        publish(GetPlaceDataErrorState(trStatic('place_unavailable')));
        return;
      }
      placeModel = PlaceModel.fromFireStore(data!, documentId: doc.id);
      final placeOverride = ImageRights.overrideFor(cId, placeModel!.name);
      if (placeOverride != null) placeModel!.image = placeOverride;
      unavailablePlaceName = null;
      publish(GetPlaceDataSuccessState());
    } catch (error) {
      if (!_disposed) {
        publish(GetPlaceDataErrorState(error.toString()));
      }
    }
  }

  List<PlaceModel> place = [];
  List<String> pId = [];
  String? placesCityId;
  bool placesLoading = false;
  String? placesError;

  void getDataPlaces(String? cId) {
    _placesSubscription?.cancel();
    final request = ++_placesRequest;
    final selectedCityId = cId ?? 'Aswan';
    placesCityId = selectedCityId;
    final staticPlaces = EgyptExpansionCatalog.placesByCity()[selectedCityId];
    if (staticPlaces != null) {
      place = staticPlaces;
      pId = place.map((p) => p.pId).toList();
      placesLoading = false;
      placesError = null;
      publish(GetPlacesSuccessState());
      return;
    }
    placesLoading = true;
    placesError = null;
    place = [];
    pId = [];
    popularPlace = [];
    popularPlaceId = [];
    searchResults = [];
    publish(GetPlaceDataLoadingState());
    _placesSubscription = _ownerStore
        .collection('cities')
        .doc(selectedCityId)
        .collection('places')
        .snapshots()
        .listen(
          (value) async {
            final revision = ++_placesRevision;
            try {
              final docs = await _completeDocuments(value.docs, city: false);
              if (_disposed ||
                  request != _placesRequest ||
                  revision != _placesRevision) {
                return;
              }
              place = CatalogCleanup.dedupePlaces(
                docs.map((doc) {
                  final model = PlaceModel.fromFireStore(
                    doc.data(),
                    documentId: doc.id,
                  );
                  final override = ImageRights.overrideFor(
                    selectedCityId,
                    model.name,
                  );
                  if (override != null) model.image = override;
                  return model;
                }).toList(),
                nameOf: (p) => p.name,
                scoreOf: (p) =>
                    (p.isPopular ? 2 : 0) + (p.rate.trim().isNotEmpty ? 1 : 0),
              );
              pId = place.map((p) => p.pId).toList();
              placesLoading = false;
              placesError = null;
              publish(GetPlacesSuccessState());
            } catch (error) {
              if (_disposed || request != _placesRequest) {
                return;
              }
              placesLoading = false;
              placesError = error.toString();
              publish(GetPlacesErrorState(error.toString()));
            }
          },
          onError: (Object error) {
            if (_disposed || request != _placesRequest) {
              return;
            }
            placesLoading = false;
            placesError = error.toString();
            publish(GetPlacesErrorState(error.toString()));
          },
        );
  }

  List<PlaceModel> popularPlace = [];
  List<String> popularPlaceId = [];

  Future<void> getPopularPlace(String? cId) async {
    FirebaseFirestore.instance
        .collection('cities')
        .doc(cId ?? 'Aswan')
        .collection('places')
        .where('isPopular', isEqualTo: true)
        .get()
        .then((value) async {
          popularPlace = [];
          popularPlaceId = [];
          for (final element in await _completeDocuments(
            value.docs,
            city: false,
          )) {
            final popular = PlaceModel.fromFireStore(
              element.data(),
              documentId: element.id,
            );
            final popularOverride = ImageRights.overrideFor(
              cId ?? 'Aswan',
              popular.name,
            );
            if (popularOverride != null) popular.image = popularOverride;
            popularPlace.add(popular);
            popularPlaceId.add(element.id);
          }
        });
  }

  /// Deletes ALL account data: wishlist, custom plans (Day1..Day7),
  /// user doc, then the Auth user. Re-authenticates with [password] first
  /// when provided (Firebase requires a recent login for deletion).
  /// Returns null on success, or an honest error message — never silent.
  Future<String?> deleteAccount({String? password}) async {
    final user = FirebaseAuth.instance.currentUser;
    final uid = user?.uid ?? uId;
    if (user == null || uid == null || uid.isEmpty) {
      return trStatic('no_account_delete');
    }
    try {
      if (password != null && password.isNotEmpty && user.email != null) {
        await user.reauthenticateWithCredential(
          EmailAuthProvider.credential(email: user.email!, password: password),
        );
      }
      final store = FirebaseFirestore.instance;
      final batch = store.batch();
      final wish = await store
          .collection('wishList')
          .doc(uid)
          .collection('yourWishList')
          .get();
      for (final doc in wish.docs) {
        batch.delete(doc.reference);
      }
      for (int day = 1; day <= 7; day++) {
        final plans = await store
            .collection('customizePlan')
            .doc(uid)
            .collection('Day$day')
            .get();
        for (final doc in plans.docs) {
          batch.delete(doc.reference);
        }
      }
      batch.delete(store.collection('wishList').doc(uid));
      batch.delete(store.collection('customizePlan').doc(uid));
      batch.delete(store.collection('users').doc(uid));
      final passkeys = PasskeyService();
      if (passkeys.isConfigured) await passkeys.revokeAll();
      await batch.commit();
      await user.delete();
      await CacheHelper.removeData(key: 'uId');
      uId = null;
      userModel = null;
      return null;
    } on FirebaseAuthException catch (e) {
      if (e.code == 'requires-recent-login') {
        return trStatic('delete_enter_password');
      }
      if (e.code == 'wrong-password' || e.code == 'invalid-credential') {
        return trStatic('delete_wrong_password');
      }
      return trStatic('delete_failed_code', {'code': e.code});
    } catch (e) {
      debugPrint('Delete account error: $e');
      return trStatic('delete_failed_connection');
    }
  }

  List<CityModel> searchList = [];
  Map<String, dynamic>? search;

  void searchCity(String searchText) {
    final query = searchText.trim();
    if (query.isEmpty) {
      search = null;
      return;
    }
    FirebaseFirestore.instance
        .collection('cities')
        .where('name', isEqualTo: query)
        .get()
        .then((value) async {
          if (value.docs.isEmpty) {
            search = null;
            return;
          }
          final docs = await _completeDocuments(value.docs, city: true);
          search = docs.isEmpty ? null : docs.first.data();
        })
        .catchError((error) {});
  }

  // Prefix search: 'Cai' matches 'Cairo'. Fills searchList; callers read it
  // directly (no new states — same pattern as the other list getters).
  void searchCityByPrefix(String query) {
    final text = query.trim();
    if (text.isEmpty) {
      searchList = [];
      return;
    }
    FirebaseFirestore.instance
        .collection('cities')
        .where('name', isGreaterThanOrEqualTo: text)
        .where('name', isLessThanOrEqualTo: '$text\uf8ff')
        .get()
        .then((value) async {
          searchList = [];
          for (final element in await _completeDocuments(
            value.docs,
            city: true,
          )) {
            searchList.add(
              CityModel.fromFireStore(element.data(), documentId: element.id),
            );
          }
        })
        .catchError((error) {});
  }

  var picker = ImagePicker();
  File? profileImage;

  Future<void> getProfileImage(ImageSource source) async {
    try {
      final cropped = await pickAndCrop(source);
      if (cropped == null) return;
      profileImage = cropped;
      publish(GetProfileImagePickedSuccessState());
    } on Exception {
      publish(GetProfileImagePickedErrorState());
    }
  }

  Future<File?> pickAndCrop(ImageSource source) async {
    final picked = await picker.pickImage(source: source);
    if (picked == null) return null;
    return cropImage(imageFile: File(picked.path));
  }

  Future<File?> cropImage({required File imageFile}) async {
    CroppedFile? croppedImage = await ImageCropper().cropImage(
      sourcePath: imageFile.path,
      uiSettings: [
        AndroidUiSettings(
          toolbarTitle: appLocale.value.languageCode == 'ar'
              ? 'تعديل الصورة'
              : 'Edit Photo',
        ),
        IOSUiSettings(
          title: appLocale.value.languageCode == 'ar'
              ? 'تعديل الصورة'
              : 'Edit Photo',
        ),
      ],
    );
    if (croppedImage == null) {
      return null;
    }
    return File(croppedImage.path);
  }

  void uploadProfileImage({
    required String email,
    required String firstName,
    required String lastName,
    required String phone,
    String? address,
  }) {
    publish(UpdateUserLoadingState());
    firebase_storage.FirebaseStorage.instance
        .ref()
        .child(
          'userProfileImage/${Uri.file(profileImage!.path).pathSegments.last}',
        )
        .putFile(profileImage!)
        .then((value) {
          value.ref
              .getDownloadURL()
              .then((value) {
                updateUserData(
                  email: email,
                  phone: phone,
                  firstName: firstName,
                  lastName: lastName,
                  image: value,
                  address: address ?? '',
                );
              })
              .catchError((error) {
                publish(UploadProfileImageErrorState());
              });
        })
        .catchError((error) {
          publish(UploadProfileImageErrorState());
        });
  }

  void updateUserData({
    required String email,
    required String firstName,
    required String lastName,
    required String phone,
    String? image,
    String? address,
  }) {
    publish(UpdateUserLoadingState());
    UserModel model = UserModel(
      email: email,
      phone: phone,
      image: image ?? userModel!.image,
      uId: userModel!.uId,
      firstName: firstName,
      lastName: lastName,
      address: address ?? '',
    );
    FirebaseFirestore.instance
        .collection('users')
        .doc(userModel!.uId)
        .update(model.toFireStore())
        .then((value) {
          publish(UpdateUserSuccessState());
          getUserData();
        })
        .catchError((error) {
          publish(UpdateUserErrorState());
        });
  }

  void addWishList({
    required String wishListCityID,
    required String wishListName,
    required String wishListImage,
    required String wishListHistory,
    required String wishListLocation,
    required List<String> wishListTimeOfDay,
    required String wishListTickets,
    required String wishListId,
    required String wishListAddress,
    required String wishListRate,
    required bool wishListIsPopular,
    String wishListCityName = '',
    String wishListCityNameAr = '',
  }) {
    WishListModel model = WishListModel(
      wishListCityID: wishListCityID,
      wishListCityName: wishListCityName,
      wishListCityNameAr: wishListCityNameAr,
      wishListName: wishListName,
      wishListHistory: wishListHistory,
      wishListTimeOfDay: wishListTimeOfDay,
      wishListImage: wishListImage,
      wishListLocation: wishListLocation,
      wishListTickets: wishListTickets,
      wishListId: wishListId,
      wishListIsPopular: wishListIsPopular,
      wishListAddress: wishListAddress,
      wishListRate: wishListRate,
      uId: userModel?.uId ?? GuestDataStore.guestUid,
    );
    if (_planUid == null) {
      // Guest: save on device; merges into the account on sign-in.
      GuestDataStore.addWishlist(model).then((_) {
        wishList = GuestDataStore.wishlist;
        publish(AddToFavoriteSuccessState());
      });
      return;
    }
    FirebaseFirestore.instance
        .collection('wishList')
        .doc(uId)
        .collection('yourWishList')
        .doc(wishListId)
        .set(model.toFireStore())
        .then((value) {
          publish(AddToFavoriteSuccessState());
        })
        .catchError((error) {
          publish(AddToFavoriteErrorState(error.toString()));
        });
  }

  List<WishListModel> wishList = [];
  WishListModel? wishListModel;

  void getWishListData(String? cId, String? userID) async {
    await _wishListSubscription?.cancel();
    _wishListSubscription = null;
    final uid = _authenticatedUid();
    wishListError = null;
    if (uid == null || uid.trim().isEmpty) {
      // Guest wishlist lives on device (filtered like the account one).
      wishList = GuestDataStore.wishlist
          .where((e) => cId == null || e.wishListCityID == cId)
          .toList();
      publish(GetWishListSuccessState());
      return;
    }
    void fail(Object error) {
      if (_disposed) {
        return;
      }
      wishList = [];
      wishListError = error.toString();
      publish(GetWishListErrorState(wishListError!));
    }

    try {
      final query = _ownerStore
          .collection('wishList')
          .doc(uid)
          .collection('yourWishList');
      _wishListSubscription =
          (cId == null ? query : query.where('wishListCityID', isEqualTo: cId))
              .snapshots()
              .listen((event) async {
                if (_disposed || _authenticatedUid() != uid) {
                  return;
                }
                final entries = <WishListModel>[];
                try {
                  for (var element in event.docs) {
                    if (element.data()['uId'] == uid) {
                      final entry = WishListModel.fromFireStore(element.data());
                      entry.unavailableReason = await _savedEntryIssue(
                        element.data(),
                        'wishList',
                      );
                      entries.add(entry);
                    }
                  }
                  if (_disposed || _authenticatedUid() != uid) {
                    return;
                  }
                  wishList = entries;
                  wishListError = null;
                  publish(GetWishListSuccessState());
                } catch (error) {
                  fail(error);
                }
              }, onError: fail);
    } catch (error) {
      fail(error);
    }
  }

  void deleteWishList(String wishListId) {
    if (_planUid == null) {
      GuestDataStore.removeWishlist(wishListId).then((_) {
        wishList = GuestDataStore.wishlist;
        publish(UnFavoriteSuccessState());
      });
      return;
    }
    FirebaseFirestore.instance
        .collection("wishList")
        .doc(uId)
        .collection("yourWishList")
        .doc(wishListId)
        .delete()
        .then((value) {
          publish(UnFavoriteSuccessState());
        });
  }

  void addMyPlan({
    required int index,
    required String planCityID,
    required String planName,
    required String planImage,
    required String planHistory,
    required String planLocation,
    required List<String> planTimeOfDay,
    required String planTickets,
    required String planId,
    required String planAddress,
    required String planRate,
    required bool planIsPopular,
    required int indexOfDay,
    required DateTime dateTime,
    DateTime? startDate,
  }) {
    PlanModel planModel = PlanModel(
      planName: planName,
      planHistory: planHistory,
      planTimeOfDay: planTimeOfDay,
      planImage: planImage,
      planLocation: planLocation,
      planTickets: planTickets,
      planId: planId,
      planIsPopular: planIsPopular,
      planAddress: planAddress,
      planRate: planRate,
      planCityID: planCityID,
      uId: userModel?.uId ?? GuestDataStore.guestUid,
      indexOfDays: indexOfDay,
      dateTime: dateTime,
    );
    final Map<String, dynamic> planData = planModel.toFireStore();
    // TRIPSO v3: the trip start date lives on the Day1 doc only, so the
    // planner countdown can read it back (see loadAllPlanDays). It is NOT
    // part of PlanModel.toFireStore().
    if (startDate != null && indexOfDay == 1) {
      planData['startDate'] = Timestamp.fromDate(startDate);
      NotificationService.instance.scheduleTripReminder(
        cityName: planCityID,
        startDate: startDate,
      );
    }
    if (_planUid == null) {
      // Guest: plan on device; merges into the account on sign-in.
      GuestDataStore.addPlan(
        GuestPlanEntry(day: index, plan: planModel, startDate: startDate),
      ).then((_) => publish(AddPlanSuccessState()));
      return;
    }
    FirebaseFirestore.instance
        .collection("customizePlan")
        .doc(uId)
        .collection('Day$index')
        .doc(planId)
        .set(planData)
        .then((value) {
          publish(AddPlanSuccessState());
        })
        .catchError((error) {
          publish(AddPlanErrorState(error));
        });
  }

  List<PlanModel> allPlan = [];
  PlanModel? allPlanModel;

  /// Guest plans from device storage, grouped like the account ones.
  void _loadGuestPlans() {
    final String? cId = cityModel?.cId;
    final days = <int, List<PlanModel>>{
      for (int day = 1; day <= 7; day++) day: <PlanModel>[],
    };
    DateTime? start;
    for (final entry in GuestDataStore.plans) {
      if (cId != null && entry.plan.planCityID != cId) continue;
      days[entry.day]!.add(entry.plan);
      if (entry.day == 1 && start == null) start = entry.startDate;
    }
    plansLoading = false;
    plansError = null;
    allDaysPlans = days;
    allPlan = days.values.expand((e) => e).toList();
    currentTripStartDate = start;
    publish(LoadAllPlanDaysSuccessState());
  }

  Future<void> getMyAllPlan(
    String? cId,
    String? userID,
    int indexOfMyPlan,
  ) async {
    await _plansSubscription?.cancel();
    _plansSubscription = null;
    final uid = _planUid;
    if (uid == null) {
      _loadGuestPlans();
      return;
    }
    plansError = null;
    try {
      _plansSubscription = _ownerStore
          .collection('customizePlan')
          .doc(uid)
          .collection('Day$indexOfMyPlan')
          .where('planCityID', isEqualTo: cId)
          .snapshots()
          .listen((event) async {
            if (_disposed || _planUid != uid) {
              return;
            }
            final entries = <PlanModel>[];
            try {
              for (var element in event.docs) {
                if (element.data()['uId'] == uid) {
                  final entry = PlanModel.fromFireStore(element.data());
                  entry.unavailableReason = await _savedEntryIssue(
                    element.data(),
                    'plan',
                  );
                  entries.add(entry);
                }
              }
              if (_disposed || _planUid != uid) {
                return;
              }
              allPlan = entries;
              publish(LoadAllPlanDaysSuccessState());
            } catch (error) {
              _planReadFailed(error);
            }
          }, onError: _planReadFailed);
    } catch (error) {
      _planReadFailed(error);
    }
  }

  void deleteMyPlan(String myPlanId, int indexOfMyPlan) {
    if (_planUid == null) {
      GuestDataStore.removePlan(myPlanId, indexOfMyPlan).then((_) {
        _loadGuestPlans();
        publish(DeleteMyPlanSuccessState());
      });
      return;
    }
    FirebaseFirestore.instance
        .collection("customizePlan")
        .doc(uId)
        .collection("Day$indexOfMyPlan")
        .doc(myPlanId)
        .delete()
        .then((value) {
          publish(DeleteMyPlanSuccessState());
        });
  }

  List<BestPLanModel> bestPlan = [];
  List<String> bestPlanId = [];
  String? bestPlansCityId;
  bool bestPlansLoading = false;
  String? bestPlansError;

  void getAllBestPlan(String? cId) {
    _bestPlanSubscription?.cancel();
    final selectedCityId = cId ?? 'Aswan';
    bestPlansCityId = selectedCityId;
    bestPlansLoading = true;
    bestPlansError = null;
    bestPlan = [];
    bestPlanId = [];
    publish(GetBestPlanLoadingState());
    _bestPlanSubscription = FirebaseFirestore.instance
        .collection('cities')
        .doc(selectedCityId)
        .collection('bestplan')
        .snapshots()
        .listen(
          (value) async {
            if (_disposed || bestPlansCityId != selectedCityId) {
              return;
            }
            bestPlan = [];
            bestPlanId = [];
            for (var element in value.docs) {
              bestPlan.add(BestPLanModel.fromFireStore(element.data()));
              bestPlanId.add(element.id);
            }
            bestPlansLoading = false;
            bestPlansError = null;
            publish(GetBestPlanSuccessState());
          },
          onError: (Object error) {
            if (_disposed || bestPlansCityId != selectedCityId) {
              return;
            }
            bestPlansLoading = false;
            bestPlansError = error.toString();
            publish(GetBestPlanErrorState(error.toString()));
          },
        );
  }

  BestPLanModel? bestPLanModel;

  void getBestPlan({String? cId, String? planId}) {
    // No hard-coded plan any more: callers must pass the city/plan ids.
    // Called with no arguments (e.g. from main.dart) this is a safe no-op.
    if (cId == null || planId == null) {
      return;
    }
    publish(GetBestPlanLoadingState());
    FirebaseFirestore.instance
        .collection('cities')
        .doc(cId)
        .collection('bestplan')
        .doc(planId)
        .get()
        .then((value) {
          bestPLanModel = BestPLanModel.fromFireStore(value.data()!);
          publish(GetBestPlanSuccessState());
        })
        .catchError((error) {
          debugPrint(error.toString());
          publish(GetBestPlanErrorState(error.toString()));
        });
  }

  Best? best;

  void getDataPlaceForBestPlan(String cId, String pId) async {
    best = null;
    unavailablePlaceName = null;
    publish(GetPlaceDataLoadingState());
    try {
      final doc = await _ownerStore
          .collection('cities')
          .doc(cId)
          .collection('places')
          .doc(pId)
          .get();
      final data = doc.data();
      final accepted = await _contentFilter.accepts(data, city: false);
      if (_disposed) {
        return;
      }
      if (!accepted) {
        unavailablePlaceName = data?['name'] is String
            ? data!['name'] as String
            : pId;
        publish(
          GetPlaceDataErrorState(trStatic('place_unavailable_retained_entry')),
        );
        return;
      }
      best = Best.fromFireStore(data!, documentId: doc.id);
      final bestOverride = ImageRights.overrideFor(cId, best!.name);
      if (bestOverride != null) best!.image = bestOverride;
      publish(GetPlaceDataSuccessState());
    } catch (error) {
      if (!_disposed) {
        publish(GetPlaceDataErrorState(error.toString()));
      }
    }
  }

  // void getMyPlan(
  //   String? cId,
  //   int indexOfMyPlan,
  // ) async {
  //   FirebaseFirestore.instance
  //       .collection("cities")
  //       .doc(cId)
  //       .collection('bestplan')
  //       .doc('Abu Dhabi Best Plan')
  //       .collection('Day$indexOfMyPlan')
  //       .where('planCityID', isEqualTo: cId)
  //       .snapshots()
  //       .listen((event) {
  //     allPlan = [];
  //     for (var element in event.docs) {
  //       allPlan.add(PlanModel.fromFireStore(element.data()));
  //       print(element.data());
  //     }
  //   });
  // }

  // ---------------------------------------------------------------------------
  // TRIPSO v3 additions (Group D) — additive only, nothing above was changed.
  // ---------------------------------------------------------------------------

  /// Places matching the last [searchPlaces] call. An empty list is a valid
  /// result (no matches), not an error.
  List<PlaceModel> searchResults = [];

  /// Pagination (link 3): UI renders one page at a time.
  static const int pageSize = 20;
  int _searchPages = 1;
  List<PlaceModel> get visibleSearchResults =>
      searchResults.take(pageSize * _searchPages).toList();
  bool get hasMoreSearchResults =>
      pageSize * _searchPages < searchResults.length;
  void loadMoreSearchResults() {
    if (!hasMoreSearchResults) return;
    _searchPages++;
    publish(SearchPlacesSuccessState());
  }

  int _placesPages = 1;
  List<PlaceModel> get visiblePlaces =>
      place.take(pageSize * _placesPages).toList();
  bool get hasMorePlaces => pageSize * _placesPages < place.length;
  void loadMorePlaces() {
    if (!hasMorePlaces) return;
    _placesPages++;
    publish(GetPlacesSuccessState());
  }

  final _catalogue = <String, Future<List<Map<String, dynamic>>>>{};
  List<String>? _catalogueCities;
  int _searchRequest = 0;
  bool searchLoading = false;
  bool searchFailed = false;
  bool searchOffline = false;
  final searchCities = <PlaceModel, String>{};

  /// Category keyword sets shared with the home category pills: a place
  /// matches a category when any keyword appears in its name, history or
  /// location (including legacy places without category metadata).
  static const Map<String, List<String>> _searchCategoryKeywords = {
    'History': [
      'pyramid',
      'temple',
      'museum',
      'castle',
      'ancient',
      'pharaoh',
      'historic',
      'mosque',
      'church',
      'citadel',
      'palace',
    ],
    'Beaches': ['beach', 'sea', 'coast', 'island', 'shore', 'bay'],
    'Food': ['restaurant', 'market', 'food', 'cafe', 'cuisine', 'bazaar'],
    'Adventure': [
      'desert',
      'safari',
      'hike',
      'mountain',
      'diving',
      'snorkel',
      'dune',
    ],
    'Nature': ['park', 'garden', 'lake', 'river', 'waterfall', 'oasis'],
  };

  bool _matchesCategory(PlaceModel item, String? category) {
    if (category == null) {
      return true;
    }
    final String normalized = category.trim();
    if (normalized.isEmpty || normalized.toLowerCase() == 'all') {
      return true;
    }
    final String key =
        normalized[0].toUpperCase() + normalized.substring(1).toLowerCase();
    final List<String>? keywords = _searchCategoryKeywords[key];
    if (keywords == null) {
      return true;
    }
    final String haystack = '${item.name} ${item.history} ${item.location}'
        .toLowerCase();
    return keywords.any(haystack.contains);
  }

  // Only fetch direct public collections. An unbounded collection group can
  // also match private subcollections with the same name.
  Future<List<Map<String, dynamic>>> _readPlaces(String id) async {
    final snap = await _ownerStore
        .collection('cities')
        .doc(id)
        .collection('places')
        .get(const GetOptions(source: Source.server))
        .timeout(const Duration(seconds: 15));
    return [
      for (final doc in snap.docs) {...doc.data(), 'documentId': doc.id},
    ];
  }

  Future<List<Map<String, dynamic>>> _placesForSearch(String id) async {
    final pending = _catalogue.putIfAbsent(id, () => _readPlaces(id));
    try {
      return await pending;
    } catch (_) {
      if (identical(_catalogue[id], pending)) _catalogue.remove(id);
      rethrow;
    }
  }

  Future<void> searchPlaces({
    required String query,
    String? category,
    double? maxPrice,
  }) async {
    final request = ++_searchRequest;
    _searchPages = 1;
    bool stale() => _disposed || request != _searchRequest;
    searchLoading = true;
    searchFailed = searchOffline = false;
    publish(SearchPlacesLoadingState());
    final text = query.trim().toLowerCase();
    final found = <PlaceModel, String>{};
    bool cityMatch(String id) =>
        id.toLowerCase() == text ||
        ArabicContent.displayName(name: id, languageCode: 'ar') == text;
    bool matches(PlaceModel p, String id) {
      if (!_matchesCategory(p, category) ||
          (maxPrice != null &&
              TripBudget.parseTicketPrice(p.tickets) > maxPrice)) {
        return false;
      }
      return cityMatch(id) ||
          [
            p.name,
            p.location,
            p.address,
            ArabicContent.placeName(p, 'ar'),
            id,
            ArabicContent.displayName(name: id, languageCode: 'ar'),
          ].any((s) => s.toLowerCase().contains(text));
    }

    final loaded = [...place, ...popularPlace];
    try {
      const server = GetOptions(source: Source.server);
      _catalogueCities ??=
          (await _ownerStore
                  .collection('cities')
                  .get(server)
                  .timeout(const Duration(seconds: 15)))
              .docs
              .map((d) => d.id)
              .toList();
      final bundled = EgyptExpansionCatalog.placesByCity();
      final ids = {..._catalogueCities!, ...bundled.keys};
      final exact = ids.where(cityMatch).toList();
      final targets = exact.isEmpty ? ids.toList() : exact;
      // Limit parallel reads. Validate photos only for matching rows.
      for (var start = 0; start < targets.length; start += 8) {
        if (stale()) return;
        await Future.wait(
          targets.skip(start).take(8).map((id) async {
            if (bundled.containsKey(id)) {
              for (final p in bundled[id]!) {
                if (matches(p, id)) found[p] = id;
              }
              return;
            }
            final rows = await _placesForSearch(id);
            if (stale()) return;
            await Future.wait(
              rows.map((data) async {
                if (ContentQuality.issues(data, city: false).isNotEmpty) return;
                final p = PlaceModel.fromFireStore(
                  data,
                  documentId: data['documentId'] as String,
                );
                if (matches(p, id) &&
                    await _contentFilter.accepts(data, city: false)) {
                  found[p] = id;
                }
              }),
            );
          }),
        );
      }
    } catch (error) {
      if (stale()) return;
      final offline =
          error is SocketException ||
          error is TimeoutException ||
          (error is FirebaseException &&
              const {
                'unavailable',
                'deadline-exceeded',
                'network-request-failed',
              }.contains(error.code));
      if (!offline || loaded.isEmpty) {
        searchResults = [];
        searchCities.clear();
        searchLoading = false;
        searchFailed = true;
        publish(SearchPlacesErrorState('search_failed'));
        return;
      }
      searchOffline = true;
      found.clear();
    }
    if (stale()) return;
    for (final p in loaded) {
      final id = placesCityId ?? p.location;
      if (matches(p, id)) found[p] = id;
    }
    searchCities
      ..clear()
      ..addAll(found);
    final results = found.keys.toList()
      ..sort((a, b) => a.name.compareTo(b.name));
    searchResults = CatalogCleanup.dedupePlaces(
      results,
      nameOf: (p) => p.name,
      scoreOf: (p) =>
          (p.isPopular ? 2 : 0) + (p.rate.trim().isNotEmpty ? 1 : 0),
      scopeOf: (p) => found[p]!.toLowerCase(),
    );
    searchLoading = false;
    publish(SearchPlacesSuccessState());
  }

  /// All plan stops grouped by day index (1-based). Always has keys 1..7
  /// after a successful [loadAllPlanDays]; days with no stops hold an
  /// empty list.
  Map<int, List<PlanModel>> allDaysPlans = {};

  /// Start date of the current trip, read from a Day1 plan doc's
  /// `startDate` Timestamp when one exists. Null for old plans without one
  /// (the planner then shows no countdown).
  DateTime? currentTripStartDate;

  /// Loads EVERY `DayN` subcollection for the current user so the planner
  /// and the full-trip budget can span all days. Mirrors [getMyAllPlan]:
  /// same collection `customizePlan/{uId}/DayN`, same `planCityID` filter
  /// when a current city is loaded (no city filter when none is loaded, so
  /// plans from any city still load), same in-memory `uId` check — but for
  /// every day 1..7 instead of a single day. Also reads `startDate` from
  /// the first Day1 plan doc that has one (first non-null wins).
  /// One-shot `.get()` calls only — no new subscription, so nothing new to
  /// cancel on dispose.
  Future<void> loadAllPlanDays() async {
    final uid = _planUid;
    if (uid == null) {
      await _plansSubscription?.cancel();
      _plansSubscription = null;
      _loadGuestPlans();
      return;
    }
    plansLoading = true;
    plansError = null;
    publish(LoadAllPlanDaysLoadingState());
    try {
      final String? cId = cityModel?.cId;
      final Map<int, List<PlanModel>> days = <int, List<PlanModel>>{};
      DateTime? foundStartDate;
      for (int day = 1; day <= 7; day++) {
        Query<Map<String, dynamic>> query = _ownerStore
            .collection('customizePlan')
            .doc(uid)
            .collection('Day$day');
        if (cId != null) {
          query = query.where('planCityID', isEqualTo: cId);
        }
        final QuerySnapshot<Map<String, dynamic>> snapshot = await query.get();
        if (_disposed || _planUid != uid) {
          return;
        }
        final List<PlanModel> plans = <PlanModel>[];
        for (final QueryDocumentSnapshot<Map<String, dynamic>> doc
            in snapshot.docs) {
          final Map<String, dynamic> data = doc.data();
          if (data['uId'] != uid) continue;
          final entry = PlanModel.fromFireStore(data);
          entry.unavailableReason = await _savedEntryIssue(data, 'plan');
          plans.add(entry);
          if (day == 1 && foundStartDate == null) {
            final Object? rawStartDate = data['startDate'];
            if (rawStartDate is Timestamp) {
              foundStartDate = rawStartDate.toDate();
            }
          }
        }
        days[day] = plans;
      }
      plansLoading = false;
      allDaysPlans = days;
      // Reset when no Day1 doc carries one, so an old trip's date never
      // leaks into a newer trip that has none.
      currentTripStartDate = foundStartDate;
      publish(LoadAllPlanDaysSuccessState());
    } catch (error) {
      _planReadFailed(error);
    }
  }

  /// Stores the trip start date. When a Day1 plan is loaded, writes it as
  /// a `startDate` Timestamp (merge) into the FIRST Day1 doc — the doc id
  /// is [PlanModel.planId] (see [addMyPlan], which writes `.doc(planId)`).
  /// When no Day1 plan is loaded yet, it is kept in memory only
  /// ([currentTripStartDate]) and picked up on the next [loadAllPlanDays].
  /// Always updates [currentTripStartDate] in memory and publishes a state.
  Future<void> setTripStartDate(DateTime date) async {
    currentTripStartDate = date;
    final List<PlanModel> dayOnePlans = allDaysPlans[1] ?? const <PlanModel>[];
    if (_planUid == null) {
      await GuestDataStore.setStartDate(date);
    } else if (dayOnePlans.isNotEmpty) {
      try {
        await FirebaseFirestore.instance
            .collection('customizePlan')
            .doc(uId)
            .collection('Day1')
            .doc(dayOnePlans.first.planId)
            .set({
              'startDate': Timestamp.fromDate(date),
            }, SetOptions(merge: true));
      } catch (error) {
        debugPrint(error.toString());
      }
    }
    publish(SetTripStartDateSuccessState());
  }
}

/// App-scoped (not auto-dispose), matching the old root `BlocProvider`
/// lifetime. `main()` creates the container, runs the initial
/// `getUserData()`/`getCityData()` cascade on this notifier, and hands
/// the container to `UncontrolledProviderScope`.
final tripsoProvider = NotifierProvider<TripsoNotifier, TripsoStates>(
  TripsoNotifier.new,
);
