import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/legacy.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../core/config/supabase_config.dart';
import '../auth/providers/auth_provider.dart';
import '../catalog/models/product.dart';
import 'wishlist_store.dart';

final wishlistRepositoryProvider = Provider<WishlistRepository>(
  (ref) => SupabaseWishlistRepository(SupabaseConfig.client),
);

final wishlistAccountProvider = Provider<String?>(
  (ref) => ref.watch(authStateProvider).asData?.value?.uid,
);

final wishlistStoreProvider = ChangeNotifierProvider.autoDispose
    .family<WishlistStore, String>((ref, userId) {
      final store = WishlistStore(
        ref.watch(wishlistRepositoryProvider),
        userId,
      );
      unawaited(store.reload());
      return store;
    });

class SupabaseWishlistRepository implements WishlistRepository {
  final SupabaseClient _client;

  SupabaseWishlistRepository(this._client);

  @override
  Future<List<WishlistEntry>> load(String userId) async {
    final entries = <WishlistEntry>[];
    const pageSize = 200;
    for (var offset = 0; ; offset += pageSize) {
      final response = await _client
          .from('wishlist_items')
          .select(
            'product_id, products(*, categories(name), product_images(*))',
          )
          .eq('user_id', userId)
          .order('created_at', ascending: false)
          .order('product_id')
          .range(offset, offset + pageSize - 1);

      final sellerIds = <String>{};
      for (final row in response) {
        final prod = row['products'];
        if (prod is Map && prod['seller_id'] is String) {
          sellerIds.add(prod['seller_id'] as String);
        }
      }
      final profilesById = <String, Map<String, dynamic>>{};
      if (sellerIds.isNotEmpty) {
        try {
          final profRows = await _client
              .from('public_profiles')
              .select('id, full_name, city')
              .inFilter('id', sellerIds.toList());
          for (final p in (profRows as List).cast<Map<String, dynamic>>()) {
            if (p['id'] is String) profilesById[p['id'] as String] = p;
          }
        } catch (_) {}
      }

      for (final row in response) {
        final id = row['product_id'] as String;
        final rawProduct = row['products'] as Map<String, dynamic>?;
        Map<String, dynamic>? product;
        if (rawProduct != null) {
          product = Map<String, dynamic>.from(rawProduct);
          if (product['profiles'] == null &&
              profilesById[product['seller_id']] != null) {
            product['profiles'] = profilesById[product['seller_id']];
          }
        }
        entries.add(
          WishlistEntry(
            id,
            product == null ? null : Product.fromMap(id, product),
          ),
        );
      }
      if (response.length < pageSize) return entries;
    }
  }

  @override
  Future<void> setSaved(String userId, String id, bool saved) async {
    final table = _client.from('wishlist_items');
    if (saved) {
      await table.upsert(
        {'user_id': userId, 'product_id': id},
        onConflict: 'user_id,product_id',
        ignoreDuplicates: true,
      );
    } else {
      await table.delete().eq('user_id', userId).eq('product_id', id);
    }
  }
}
