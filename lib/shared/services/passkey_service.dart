import 'dart:convert';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:passkeys/authenticator.dart';
import 'package:passkeys/types.dart';

enum PasskeyPurpose { passkey, restore }

class PasskeyUnavailableException implements Exception {
  const PasskeyUnavailableException(this.message);
  final String message;
  @override
  String toString() => message;
}

/// Client for Tripso's WebAuthn relying-party backend.
///
/// Firebase Auth is not a WebAuthn relying party. This service therefore
/// never invents a local credential or accepts an assertion itself: the
/// backend must issue one-time challenges, verify attestation/assertions,
/// store public keys by Firebase UID, and mint a Firebase custom token.
/// The deployed Worker accepts the signed Android app origin only.
class PasskeyService {
  PasskeyService({
    http.Client? client,
    PasskeyAuthenticator? authenticator,
    FirebaseAuth? firebaseAuth,
    String? apiBaseUrl,
    String? relyingPartyId,
  }) : _client = client ?? http.Client(),
       _authenticator = authenticator ?? PasskeyAuthenticator(),
       _firebaseAuth = firebaseAuth,
       _apiBaseUrl = apiBaseUrl ?? _configuredApiBaseUrl,
       _relyingPartyId = relyingPartyId ?? _configuredRelyingPartyId;

  static const domain = 'husseinmohamed99.github.io';
  static const String _configuredApiBaseUrl = String.fromEnvironment(
    'PASSKEY_API_BASE_URL',
    defaultValue:
        'https://tripso-passkeys.hussein-mohamed-software.workers.dev',
  );
  static const String _configuredRelyingPartyId = String.fromEnvironment(
    'PASSKEY_RP_ID',
    defaultValue: domain,
  );

  final http.Client _client;
  final PasskeyAuthenticator _authenticator;
  final FirebaseAuth? _firebaseAuth;
  FirebaseAuth get _auth => _firebaseAuth ?? FirebaseAuth.instance;
  final String _apiBaseUrl;
  final String _relyingPartyId;

  bool get isConfigured {
    final uri = Uri.tryParse(_apiBaseUrl);
    return !kIsWeb &&
        defaultTargetPlatform == TargetPlatform.android &&
        uri != null &&
        uri.scheme == 'https' &&
        uri.host.isNotEmpty &&
        uri.userInfo.isEmpty &&
        !uri.hasQuery &&
        !uri.hasFragment &&
        _relyingPartyId == domain;
  }

  Uri _uri(String path) =>
      Uri.parse('${_apiBaseUrl.replaceAll(RegExp(r'/+$'), '')}$path');

  void _requireConfigured() {
    if (!isConfigured) {
      throw const PasskeyUnavailableException(
        'Passkey sign-in is not configured for this build yet.',
      );
    }
  }

  Future<Map<String, dynamic>> _post(
    String path, {
    Map<String, Object?> body = const <String, Object?>{},
    String? firebaseIdToken,
  }) async {
    _requireConfigured();
    final response = await _client
        .post(
          _uri(path),
          headers: <String, String>{
            'content-type': 'application/json',
            'accept': 'application/json',
            'user-agent': 'Tripso/2.6.0 (Android)',
            if (firebaseIdToken != null)
              'authorization': 'Bearer $firebaseIdToken',
          },
          body: jsonEncode(body),
        )
        .timeout(const Duration(seconds: 20));
    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw PasskeyUnavailableException(
        'Passkey server rejected the request (${response.statusCode}).',
      );
    }
    final decoded = jsonDecode(response.body);
    if (decoded is! Map) {
      throw const PasskeyUnavailableException(
        'Passkey server returned an invalid response.',
      );
    }
    return Map<String, dynamic>.from(decoded);
  }

  Future<String> _currentFirebaseIdToken() async {
    final user = _auth.currentUser;
    if (user == null) {
      throw const PasskeyUnavailableException(
        'Sign in first, then add a passkey.',
      );
    }
    final token = await user.getIdToken();
    if (token == null || token.isEmpty) {
      throw const PasskeyUnavailableException(
        'Could not verify the current account.',
      );
    }
    return token;
  }

  Future<void> register({required PasskeyPurpose purpose}) async {
    final idToken = await _currentFirebaseIdToken();
    final options = await _post(
      '/passkeys/register/options',
      body: <String, Object?>{
        'purpose': purpose.name,
        'relyingPartyId': _relyingPartyId,
      },
      firebaseIdToken: idToken,
    );
    final request = RegisterRequestType.fromJson(options);
    if (request.relyingParty.id != _relyingPartyId) {
      throw const PasskeyUnavailableException(
        'Passkey server returned the wrong relying party.',
      );
    }
    final response = purpose == PasskeyPurpose.restore
        ? await _authenticator.createRestoreCredential(request)
        : await _authenticator.register(request);
    await _post(
      '/passkeys/register/verify',
      body: <String, Object?>{
        'purpose': purpose.name,
        'response': response.toJson(),
      },
      firebaseIdToken: idToken,
    );
  }

  Future<UserCredential> signIn({required PasskeyPurpose purpose}) async {
    final options = await _post(
      '/passkeys/authenticate/options',
      body: <String, Object?>{
        'purpose': purpose.name,
        'relyingPartyId': _relyingPartyId,
      },
    );
    final request = AuthenticateRequestType.fromJson(options);
    if (request.relyingPartyId != _relyingPartyId) {
      throw const PasskeyUnavailableException(
        'Passkey server returned the wrong relying party.',
      );
    }
    final response = purpose == PasskeyPurpose.restore
        ? await _authenticator.getRestoreCredential(request)
        : await _authenticator.authenticate(request);
    final verified = await _post(
      '/passkeys/authenticate/verify',
      body: <String, Object?>{
        'purpose': purpose.name,
        'response': response.toJson(),
      },
    );
    final customToken = verified['customToken'];
    if (customToken is! String || customToken.isEmpty) {
      throw const PasskeyUnavailableException(
        'Passkey server did not return a sign-in token.',
      );
    }
    return _auth.signInWithCustomToken(customToken);
  }

  Future<void> revokeAll() async {
    _requireConfigured();
    final result = await _post(
      '/passkeys/revoke',
      firebaseIdToken: await _currentFirebaseIdToken(),
    );
    if (result['revoked'] != true) {
      throw const PasskeyUnavailableException('Revocation was not confirmed.');
    }
    // The server has already invalidated all keys, even on unsupported devices.
    try {
      await clearRestoreCredential();
    } catch (_) {}
  }

  Future<void> clearRestoreCredential() async {
    if (!isConfigured) return;
    await _authenticator.clearRestoreCredential();
  }
}
