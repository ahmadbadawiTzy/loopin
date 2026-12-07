import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/config/supabase_config.dart';
import '../../../core/errors/app_exception.dart';
import '../../auth/providers/auth_provider.dart';
import '../../catalog/models/product.dart';

class CartItem {
  final String id;
  final String cartId;
  final Product product;
  final DateTime createdAt;

  const CartItem({
    required this.id,
    required this.cartId,
    required this.product,
    required this.createdAt,
  });

  bool get isAvailableForCheckout =>
      product.isPublic && product.stockQuantity >= 1;
}

class CartRepository {
  final SupabaseClient _supabase;

  CartRepository({SupabaseClient? supabase})
    : _supabase = supabase ?? SupabaseConfig.client;

  Future<String> _ensureCartId(String userId) async {
    final existing = await _supabase
        .from('carts')
        .select('id')
        .eq('user_id', userId)
        .maybeSingle();
    if (existing != null) return existing['id'] as String;

    final inserted = await _supabase
        .from('carts')
        .insert({'user_id': userId})
        .select('id')
        .single();
    return inserted['id'] as String;
  }

  Future<List<CartItem>> getCartItems(String userId) async {
    try {
      final cart = await _supabase
          .from('carts')
          .select('id')
          .eq('user_id', userId)
          .maybeSingle();
      if (cart == null) return const [];

      final rows = await _supabase
          .from('cart_items')
          .select(
            'id, cart_id, created_at, products(*, categories(name), product_images(*))',
          )
          .eq('cart_id', cart['id'] as String)
          .order('created_at', ascending: false);

      final rawList = (rows as List).cast<Map<String, dynamic>>();
      final prodMaps = <Map<String, dynamic>>[];
      for (final raw in rawList) {
        final rawProd = raw['products'];
        if (rawProd is Map) {
          prodMaps.add(Map<String, dynamic>.from(rawProd));
        }
      }
      final sellerIds = prodMaps
          .where((p) => p['seller_id'] is String)
          .map((p) => p['seller_id'] as String)
          .toSet()
          .toList();
      final profilesById = <String, Map<String, dynamic>>{};
      if (sellerIds.isNotEmpty) {
        try {
          final profRows = await _supabase
              .from('public_profiles')
              .select('id, full_name, city')
              .inFilter('id', sellerIds);
          for (final p in (profRows as List).cast<Map<String, dynamic>>()) {
            if (p['id'] is String) profilesById[p['id'] as String] = p;
          }
        } catch (_) {}
      }

      final items = <CartItem>[];
      for (final map in rawList) {
        final rawProd = map['products'];
        if (rawProd is! Map) continue;
        final prodMap = Map<String, dynamic>.from(rawProd);
        if (prodMap['profiles'] == null &&
            profilesById[prodMap['seller_id']] != null) {
          prodMap['profiles'] = profilesById[prodMap['seller_id']];
        }
        items.add(
          CartItem(
            id: map['id'] as String,
            cartId: map['cart_id'] as String,
            product: Product.fromMap(prodMap['id'] as String, prodMap),
            createdAt:
                DateTime.tryParse(map['created_at'] as String? ?? '') ??
                DateTime.now(),
          ),
        );
      }
      return items;
    } catch (e) {
      throw ServerException('Gagal memuat keranjang: $e');
    }
  }

  Future<void> addToCart({
    required String userId,
    required String productId,
  }) async {
    try {
      final cartId = await _ensureCartId(userId);
      await _supabase.from('cart_items').upsert({
        'cart_id': cartId,
        'product_id': productId,
        'quantity': 1,
      }, onConflict: 'cart_id,product_id');
    } catch (e) {
      throw ServerException('Gagal menambahkan ke keranjang: $e');
    }
  }

  Future<void> removeFromCart({
    required String userId,
    required String productId,
  }) async {
    try {
      final cart = await _supabase
          .from('carts')
          .select('id')
          .eq('user_id', userId)
          .maybeSingle();
      if (cart == null) return;
      await _supabase
          .from('cart_items')
          .delete()
          .eq('cart_id', cart['id'] as String)
          .eq('product_id', productId);
    } catch (e) {
      throw ServerException('Gagal menghapus item dari keranjang: $e');
    }
  }

  Future<void> removeMultiple({
    required String userId,
    required List<String> productIds,
  }) async {
    if (productIds.isEmpty) return;
    final cart = await _supabase
        .from('carts')
        .select('id')
        .eq('user_id', userId)
        .maybeSingle();
    if (cart == null) return;
    await _supabase
        .from('cart_items')
        .delete()
        .eq('cart_id', cart['id'] as String)
        .inFilter('product_id', productIds);
  }
}

final cartRepositoryProvider = Provider<CartRepository>(
  (ref) => CartRepository(),
);

final cartItemsProvider = FutureProvider<List<CartItem>>((ref) async {
  final user = ref.watch(authStateProvider).asData?.value;
  if (user == null) return const [];
  return ref.watch(cartRepositoryProvider).getCartItems(user.uid);
});
