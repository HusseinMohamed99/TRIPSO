import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:tripso/mobile/screens/on_boarding/on_boarding_screen.dart';
import 'package:tripso/shared/components/navigator.dart';
import 'package:tripso/shared/network/cache_helper.dart';
import 'package:tripso/shared/services/passkey_service.dart';

void logOut(BuildContext context) async {
  try {
    await PasskeyService().clearRestoreCredential();
  } catch (_) {}
  await FirebaseAuth.instance.signOut();
  final success = await CacheHelper.removeData(key: 'uId');

  if (!context.mounted) return;

  if (success) {
    navigateAndFinish(context, routeName: OnBoard.routeName);
  }
}
