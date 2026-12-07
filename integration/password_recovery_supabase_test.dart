import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:loopin/features/auth/data/auth_repository.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class _PkceStorage extends GotrueAsyncStorage {
  final values = <String, String>{};

  @override
  Future<String?> getItem({required String key}) async => values[key];

  @override
  Future<void> setItem({required String key, required String value}) async {
    values[key] = value;
  }

  @override
  Future<void> removeItem({required String key}) async {
    values.remove(key);
  }
}

void main() {
  test(
    'Supabase recovery email exchanges a code and changes the password',
    () async {
      final api = Uri.parse(Platform.environment['LOOPIN_TEST_SUPABASE_URL']!);
      final mail = Uri.parse(Platform.environment['LOOPIN_TEST_MAIL_URL']!);
      final key = Platform.environment['LOOPIN_TEST_PUBLISHABLE_KEY']!;
      expect(api.host, '127.0.0.1');
      expect(mail.host, '127.0.0.1');

      final client = SupabaseClient(
        api.toString(),
        key,
        authOptions: AuthClientOptions(pkceAsyncStorage: _PkceStorage()),
      );
      addTearDown(client.dispose);
      final repository = SupabaseAuthRepository(supabase: client);
      final http = HttpClient();
      addTearDown(() => http.close(force: true));

      final email =
          'recovery-${DateTime.now().microsecondsSinceEpoch}@example.test';
      const oldPassword = 'Loopin-test-old-17!';
      const newPassword = 'Loopin-test-new-32!';
      final signedUp = await client.auth.signUp(
        email: email,
        password: oldPassword,
      );
      final userId = signedUp.user!.id;
      await client.auth.signOut();
      await repository.sendPasswordReset(email);

      List<Object?> messages = const [];
      for (var attempt = 0; attempt < 25 && messages.isEmpty; attempt++) {
        final uri = mail
            .resolve('/api/v1/search')
            .replace(queryParameters: {'query': 'to:$email'});
        final response = await (await http.getUrl(uri)).close();
        expect(response.statusCode, HttpStatus.ok);
        final result =
            jsonDecode(await utf8.decoder.bind(response).join()) as Map;
        messages = result['messages'] as List<Object?>;
        if (messages.isEmpty) {
          await Future<void>.delayed(const Duration(milliseconds: 200));
        }
      }
      expect(messages, hasLength(1));
      final id = (messages.single as Map)['ID'] as String;
      final messageResponse = await (await http.getUrl(
        mail.resolve('/api/v1/message/$id'),
      )).close();
      expect(messageResponse.statusCode, HttpStatus.ok);
      final message =
          jsonDecode(await utf8.decoder.bind(messageResponse).join()) as Map;
      final html = message['HTML'] as String;
      final href = RegExp(r'href="([^"]+)"').firstMatch(html)!.group(1)!;
      final verify = Uri.parse(href.replaceAll('&amp;', '&'));
      expect(verify.host, api.host);
      expect(verify.port, api.port);

      final request = await http.getUrl(verify);
      request.followRedirects = false;
      final verification = await request.close();
      final callback = Uri.parse(
        verification.headers.value(HttpHeaders.locationHeader)!,
      );
      await verification.drain<void>();
      expect(callback.scheme, 'id.loopin.app');
      expect(callback.host, 'auth-callback');
      final code = callback.queryParameters['code'];
      expect(code, isNotEmpty);

      final event = repository.passwordRecoveryChanges.firstWhere(
        (id) => id != null,
      );
      await client.auth.exchangeCodeForSession(code!);
      expect(await event.timeout(const Duration(seconds: 5)), userId);
      await repository.updateRecoveredPassword(
        userId: userId,
        password: newPassword,
      );
      await repository.endPasswordRecovery();
      expect(repository.currentUser, isNull);

      await expectLater(
        client.auth.signInWithPassword(email: email, password: oldPassword),
        throwsA(isA<AuthException>()),
      );
      final session = await client.auth.signInWithPassword(
        email: email,
        password: newPassword,
      );
      expect(session.user?.id, userId);
    },
    timeout: const Timeout(Duration(seconds: 30)),
  );
}
