import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:loopin/features/auth/data/auth_repository.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

void main() {
  test(
    'signup without a session succeeds without writing the profile',
    () async {
      final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
      addTearDown(() => server.close(force: true));
      final client = SupabaseClient(
        'http://127.0.0.1:${server.port}',
        'test-key',
        authOptions: const AuthClientOptions(
          authFlowType: AuthFlowType.implicit,
        ),
      );
      addTearDown(client.dispose);

      final paths = <String>[];
      server.listen((request) async {
        paths.add(request.uri.path);
        await request.drain<void>();
        request.response.headers.contentType = ContentType.json;
        if (request.uri.path == '/auth/v1/signup') {
          request.response.write('''
          {
            "id": "00000000-0000-0000-0000-000000000001",
            "aud": "authenticated",
            "email": "buyer@example.test",
            "created_at": "2026-12-07T00:00:00Z"
          }
        ''');
        } else {
          request.response.statusCode = HttpStatus.forbidden;
          request.response.write('{"message":"Access denied"}');
        }
        await request.response.close();
      });

      final repository = SupabaseAuthRepository(supabase: client);
      final profile = await repository.register(
        email: 'buyer@example.test',
        password: 'test-password',
        fullName: 'Pembeli Uji',
      );

      expect(profile.fullName, 'Pembeli Uji');
      expect(repository.currentUser, isNull);
      expect(paths, ['/auth/v1/signup']);
    },
  );
}
