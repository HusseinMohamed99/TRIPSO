import 'package:flutter_test/flutter_test.dart';
import 'package:tripso/shared/services/passkey_service.dart';

void main() {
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
