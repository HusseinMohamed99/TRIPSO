import 'package:flutter/foundation.dart';
import 'package:tripso/shared/network/cache_helper.dart';
import 'package:tripso/shared/services/passkey_service.dart';

/// Silent zero-touch restore (link 1, DESIGN.md §14).
///
/// The user never sees passkey talk in sign-in/sign-up/reset. While
/// signed in we silently create a restore credential (transferred with
/// the device backup, verified server-side by the existing Worker).
/// On a new phone, first open silently attempts restore before any
/// sign-in screen; success shows at most «مرحبًا بعودتك». Cleared on
/// sign-out and account deletion. No MAC address is used anywhere:
/// Android cannot read the real MAC since Android 10 and it is
/// randomized per network.
abstract interface class RestoreGateway {
  bool get isConfigured;
  bool get isSignedIn;
  Future<void> createRestoreCredential();
  Future<String?> restoreSignIn();
  Future<void> clearRestoreCredential();
}

class PasskeyRestoreGateway implements RestoreGateway {
  PasskeyRestoreGateway([PasskeyService? service, bool Function()? signedIn])
    : _service = service ?? PasskeyService(),
      _signedIn = signedIn;
  final PasskeyService _service;
  final bool Function()? _signedIn;

  @override
  bool get isConfigured => _service.isConfigured;
  @override
  bool get isSignedIn => _signedIn?.call() ?? false;
  @override
  Future<void> createRestoreCredential() =>
      _service.register(purpose: PasskeyPurpose.restore);
  @override
  Future<String?> restoreSignIn() async {
    final credential = await _service.signIn(purpose: PasskeyPurpose.restore);
    return credential.user?.uid;
  }

  @override
  Future<void> clearRestoreCredential() => _service.clearRestoreCredential();
}

enum SilentRestoreOutcome { restored, notAvailable, alreadySignedIn, failed }

class SilentRestore {
  SilentRestore({
    RestoreGateway? gateway,
    this._onRestored,
    this._hasLocalAccount,
  }) : _gateway = gateway ?? PasskeyRestoreGateway();

  static const String _createdKey = 'tripso_restore_credential_created';
  static const String _attemptedKey = 'tripso_restore_attempted';

  final RestoreGateway _gateway;
  final Future<void> Function(String uid)? _onRestored;
  final bool Function()? _hasLocalAccount;

  bool get _localAccount =>
      _hasLocalAccount?.call() ??
      (CacheHelper.getData(key: 'uId') as String?)?.isNotEmpty == true;

  /// After any successful sign-in/sign-up: create the restore
  /// credential silently, once. Failures are invisible to the user;
  /// the next sign-in retries.
  Future<bool> ensureCreatedAfterSignIn() async {
    if (!_gateway.isConfigured) return false;
    if (CacheHelper.getData(key: _createdKey) == true) return true;
    try {
      await _gateway.createRestoreCredential();
      await CacheHelper.saveData(key: _createdKey, value: true);
      return true;
    } catch (error) {
      debugPrint('silent restore creation deferred: $error');
      return false;
    }
  }

  /// First open on a (possibly new) phone, before any sign-in screen.
  /// Attempts at most once per install unless it succeeds; a guest who
  /// never had an account simply continues as guest.
  Future<SilentRestoreOutcome> attemptOnFirstOpen() async {
    if (_localAccount || _gateway.isSignedIn) {
      return SilentRestoreOutcome.alreadySignedIn;
    }
    if (!_gateway.isConfigured) return SilentRestoreOutcome.notAvailable;
    if (CacheHelper.getData(key: _attemptedKey) == true) {
      return SilentRestoreOutcome.notAvailable;
    }
    await CacheHelper.saveData(key: _attemptedKey, value: true);
    try {
      final uid = await _gateway.restoreSignIn();
      if (uid == null || uid.isEmpty) return SilentRestoreOutcome.failed;
      await CacheHelper.saveData(key: 'uId', value: uid);
      await CacheHelper.saveData(key: _createdKey, value: true);
      await _onRestored?.call(uid);
      return SilentRestoreOutcome.restored;
    } catch (error) {
      debugPrint('silent restore not available: $error');
      return SilentRestoreOutcome.failed;
    }
  }

  /// Sign-out / account deletion: the next person on this phone must
  /// not silently land in the previous account.
  Future<void> clearOnSignOut() async {
    try {
      await _gateway.clearRestoreCredential();
    } catch (_) {}
    await CacheHelper.removeData(key: _createdKey);
    await CacheHelper.removeData(key: _attemptedKey);
  }
}
