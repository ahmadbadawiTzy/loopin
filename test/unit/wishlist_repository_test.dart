import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:loopin/features/wishlist/wishlist_provider.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

void main() {
  test('Supabase repository uses the Wishlist REST contract', () async {
    final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    addTearDown(() => server.close(force: true));
    final client = SupabaseClient(
      'http://127.0.0.1:${server.port}',
      'test-key',
    );
    addTearDown(client.dispose);
    final requests = <(String, Uri, String, String?)>[];
    server.listen((request) async {
      final body = await utf8.decoder.bind(request).join();
      requests.add((
        request.method,
        request.uri,
        body,
        request.headers.value('prefer'),
      ));
      if (request.method == 'GET') {
        request.response.headers.contentType = ContentType.json;
        request.response.write('[{"product_id":"coat","products":null}]');
      } else {
        request.response.statusCode = HttpStatus.noContent;
      }
      await request.response.close();
    });
    final repository = SupabaseWishlistRepository(client);

    final entries = await repository.load('buyer');
    expect(entries.single.id, 'coat');
    expect(entries.single.product, isNull);
    await repository.setSaved('buyer', 'coat', true);
    await repository.setSaved('buyer', 'coat', false);

    expect(requests.map((request) => request.$1), ['GET', 'POST', 'DELETE']);
    expect(requests.map((request) => request.$2.path).toSet(), {
      '/rest/v1/wishlist_items',
    });
    expect(requests[0].$2.queryParameters['user_id'], 'eq.buyer');
    expect(requests[1].$2.queryParameters['on_conflict'], 'user_id,product_id');
    expect(jsonDecode(requests[1].$3), {
      'user_id': 'buyer',
      'product_id': 'coat',
    });
    expect(requests[1].$4, contains('resolution=ignore-duplicates'));
    expect(requests[2].$2.queryParameters, {
      'user_id': 'eq.buyer',
      'product_id': 'eq.coat',
    });
  });
}
