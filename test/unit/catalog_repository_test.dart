import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:loopin/core/errors/app_exception.dart';
import 'package:loopin/features/catalog/data/catalog_repository.dart';
import 'package:supabase_flutter/supabase_flutter.dart' hide StorageException;

void main() {
  test(
    'categories preserve empty results and surface backend errors',
    () async {
      final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
      addTearDown(() => server.close(force: true));
      final client = SupabaseClient(
        'http://127.0.0.1:${server.port}',
        'test-key',
      );
      addTearDown(client.dispose);
      var fail = false;
      server.listen((request) async {
        request.response.headers.contentType = ContentType.json;
        if (fail) {
          request.response.statusCode = HttpStatus.forbidden;
          request.response.write('{"message":"Access denied"}');
        } else {
          request.response.write('[]');
        }
        await request.response.close();
      });
      final repository = SupabaseCatalogRepository(supabase: client);
      expect(await repository.getCategories(), isEmpty);
      fail = true;
      await expectLater(
        repository.getCategories(),
        throwsA(isA<ServerException>()),
      );
    },
  );
}
