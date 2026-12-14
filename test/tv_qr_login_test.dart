import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:ygntv_customer/auth/auth_service.dart';
import 'package:ygntv_customer/auth/tv_qr_login_payload.dart';

void main() {
  const requestId = '6b2df0e1-8888-4999-aaaa-001122334455';
  final challenge = List.filled(64, 'a').join();

  group('TvQrLoginPayload', () {
    test('accepts a valid YGNTV TV-login URI', () {
      final payload = TvQrLoginPayload.tryParse(
        'yangontv://tv-login?request_id=$requestId&challenge=$challenge',
      );

      expect(payload?.requestId, requestId);
      expect(payload?.challenge, challenge);
    });

    test('rejects unrelated, malformed, duplicate, and extended payloads', () {
      expect(
        TvQrLoginPayload.tryParse(
          'https://tv-login?request_id=$requestId&challenge=$challenge',
        ),
        isNull,
      );
      expect(
        TvQrLoginPayload.tryParse(
          'yangontv://tv-login?request_id=bad&challenge=$challenge',
        ),
        isNull,
      );
      expect(
        TvQrLoginPayload.tryParse(
          'yangontv://tv-login?request_id=$requestId&challenge=short',
        ),
        isNull,
      );
      expect(
        TvQrLoginPayload.tryParse(
          'yangontv://tv-login?request_id=$requestId&request_id=$requestId&challenge=$challenge',
        ),
        isNull,
      );
      expect(
        TvQrLoginPayload.tryParse(
          'yangontv://tv-login?request_id=$requestId&challenge=$challenge&user=admin',
        ),
        isNull,
      );
    });
  });

  group('AuthService TV QR methods', () {
    test('inspect sends the QR credentials with the signed-in phone token', () async {
      late http.Request captured;
      final service = AuthService(
        client: MockClient((request) async {
          captured = request;
          return http.Response(
            jsonEncode({
              'success': true,
              'data': {
                'device_name': 'YGNTV Living Room',
                'platform': 'android_tv',
                'app_version': '1.0.0',
              },
            }),
            200,
          );
        }),
        tokenReader: () async => 'phone-session-token',
      );

      final preview = await service.inspectTvQrLogin(
        requestId: requestId,
        challenge: challenge,
      );

      expect(captured.method, 'POST');
      expect(captured.url.path, '/api/tv/auth/qr/inspect');
      expect(
        captured.headers.entries.any(
          (entry) =>
              entry.key.toLowerCase() == 'authorization' &&
              entry.value == 'Bearer phone-session-token',
        ),
        isTrue,
      );
      expect(jsonDecode(captured.body), {
        'request_id': requestId,
        'challenge': challenge,
      });
      expect(preview['device_name'], 'YGNTV Living Room');
    });

    test('approve posts the explicit approval credentials', () async {
      late http.Request captured;
      final service = AuthService(
        client: MockClient((request) async {
          captured = request;
          return http.Response(
            jsonEncode({'success': true, 'data': {'approved': true}}),
            200,
          );
        }),
        tokenReader: () async => 'phone-session-token',
      );

      await service.approveTvQrLogin(
        requestId: requestId,
        challenge: challenge,
      );

      expect(captured.method, 'POST');
      expect(captured.url.path, '/api/tv/auth/qr/approve');
      expect(jsonDecode(captured.body), {
        'request_id': requestId,
        'challenge': challenge,
      });
    });
  });
}
