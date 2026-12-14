import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:ygntv_customer/auth/auth_service.dart';
import 'package:ygntv_customer/screens/account_screen.dart';

class _UnavailableProfileService extends AuthService {
  _UnavailableProfileService()
    : super(client: MockClient((_) async => http.Response('{}', 200)));

  @override
  Future<TvProfileData> getProfile() async {
    throw StateError('Profile unavailable in widget test');
  }
}

void main() {
  testWidgets('Account exposes the TV QR sign-in scanner entry', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: ThemeData.dark(useMaterial3: true),
        home: Scaffold(
          body: AccountScreen(
            service: _UnavailableProfileService(),
            session: const AuthSession(
              token: 'test-token',
              userId: '42',
              name: 'QA User',
              email: 'qa@example.org',
            ),
            onSignOut: () async {},
          ),
        ),
      ),
    );
    await tester.pump();

    expect(find.text('Sign in to your TV'), findsOneWidget);
    expect(
      find.text('Scan and approve the sign-in code shown on your TV.'),
      findsOneWidget,
    );
    expect(find.text('My Library'), findsOneWidget);
  });
}
