import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tripso/shared/services/passkey_service.dart';

void main() {
  test('Android sends identified JSON requests to the deployed RP', () async {
    final requests = <http.Request>[];
    final service = PasskeyService(
      client: MockClient((request) async {
        requests.add(request);
        return http.Response('{}', 403);
      }),
    );
    for (final purpose in PasskeyPurpose.values) {
      await expectLater(
        service.signIn(purpose: purpose),
        throwsA(isA<PasskeyUnavailableException>()),
      );
      final request = requests.last;
      expect(
        request.url.toString(),
        'https://tripso-passkeys.hussein-mohamed-software.workers.dev/passkeys/authenticate/options',
      );
      expect(request.headers['user-agent'], startsWith('Tripso/'));
      expect(request.headers['accept'], 'application/json');
      expect(request.headers.containsKey('authorization'), isFalse);
      expect(jsonDecode(request.body), {
        'purpose': purpose.name,
        'relyingPartyId': PasskeyService.domain,
      });
    }
  });

  test('أغيّر الهاتف فلا يدّعي التطبيق استعادة غير مهيأة', () async {
    final service = PasskeyService(apiBaseUrl: '', relyingPartyId: '');
    expect(service.isConfigured, isFalse);
    await expectLater(
      service.signIn(purpose: PasskeyPurpose.restore),
      throwsA(isA<PasskeyUnavailableException>()),
    );
  });

  test('أرفض إعداد Passkey غير آمن أو ناقص', () {
    expect(
      PasskeyService(
        apiBaseUrl: 'http://example.com',
        relyingPartyId: 'example.com',
      ).isConfigured,
      isFalse,
    );
    expect(
      PasskeyService(
        apiBaseUrl: 'https://auth.example.com',
        relyingPartyId: '',
      ).isConfigured,
      isFalse,
    );
  });
}
