import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:mychoice_app/features/auth/data/repositories/supabase_auth_repository.dart';
import 'package:mychoice_app/features/auth/domain/repositories/auth_repository.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

void main() {
  test('register asks Supabase to redirect confirmation to the app', () async {
    Uri? capturedUri;
    Map<String, dynamic>? capturedBody;
    final client = SupabaseClient(
      'http://localhost:54321',
      'test-publishable-key',
      authOptions: const AuthClientOptions(
        authFlowType: AuthFlowType.implicit,
      ),
      httpClient: MockClient((request) async {
        capturedUri = request.url;
        capturedBody = jsonDecode(request.body) as Map<String, dynamic>;
        return http.Response(
          jsonEncode({
            'id': '11111111-1111-1111-1111-111111111111',
            'aud': 'authenticated',
            'role': 'authenticated',
            'email': 'new@example.com',
            'email_confirmed_at': null,
            'phone': '',
            'confirmed_at': null,
            'last_sign_in_at': null,
            'app_metadata': {
              'provider': 'email',
              'providers': ['email'],
            },
            'user_metadata': {'full_name': 'New User'},
            'identities': [],
            'created_at': '2026-01-01T00:00:00Z',
            'updated_at': '2026-01-01T00:00:00Z',
            'is_anonymous': false,
          }),
          200,
          headers: {'content-type': 'application/json'},
        );
      }),
    );
    final repository = SupabaseAuthRepository(client);

    final result = await repository.register(
      const RegistrationData(
        email: 'new@example.com',
        password: 'Password1',
        name: 'New User',
      ),
    );

    expect(result.session, isNull);
    expect(result.user.email, 'new@example.com');
    expect(capturedUri, isNotNull);
    expect(capturedUri!.path, endsWith('/auth/v1/signup'));
    expect(
      capturedUri!.queryParameters['redirect_to'],
      'mychoice://login-callback',
    );
    expect(
      capturedUri!.queryParameters['redirect_to'],
      isNot(contains('localhost')),
    );
    expect(capturedBody?['email'], 'new@example.com');
    expect(
      (capturedBody?['data'] as Map?)?['full_name'],
      'New User',
    );
  });
}
