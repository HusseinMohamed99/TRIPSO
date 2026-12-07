import 'package:firebase_auth/firebase_auth.dart';
import 'package:tripso/shared/constants/constants.dart';
import 'package:tripso/shared/network/cache_helper.dart';

/// Firebase Auth owns identity; preferences only cache it between launches.
Future<void> reconcileAuthIdentity({
  String? Function()? authenticatedUid,
}) async {
  final uid =
      (authenticatedUid ?? () => FirebaseAuth.instance.currentUser?.uid)();
  final cached = CacheHelper.getData(key: 'uId');
  uId = uid == null || uid.trim().isEmpty ? null : uid;
  if (uId == null) {
    if (cached != null) await CacheHelper.removeData(key: 'uId');
  } else if (cached != uId) {
    await CacheHelper.saveData(key: 'uId', value: uId);
  }
}
