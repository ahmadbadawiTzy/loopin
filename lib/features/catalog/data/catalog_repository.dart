import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/config/supabase_config.dart';
import '../../../core/constants/app_constants.dart';
import '../../../core/errors/app_exception.dart';
import '../../../core/logging/app_logger.dart';
import '../models/category.dart';
import '../models/product.dart';

class PaginatedProducts {
  final List<Product> products;
  final bool hasMore;

  const PaginatedProducts({required this.products, required this.hasMore});
}

abstract class CatalogRepository {
  Future<List<Category>> getCategories();
  Future<PaginatedProducts> getPublicProducts({
    String? categoryId,
    String? keyword,
    List<String>? conditions,
    List<String>? sizes,
    int? minPrice,
    int? maxPrice,
    String sortBy = 'latest',
    int offset = 0,
    int limit = AppConstants.catalogPageSize,
  });
  Future<Product?> getProductById(String id);
}

class SupabaseCatalogRepository implements CatalogRepository {
  final SupabaseClient _supabase;

  SupabaseCatalogRepository({SupabaseClient? supabase})
    : _supabase = supabase ?? SupabaseConfig.client;

  @override
  Future<List<Category>> getCategories() async {
    try {
      final response = await _supabase
          .from('categories')
          .select()
          .eq('is_active', true)
          .order('sort_order', ascending: true);

      return response
          .map((item) => Category.fromMap(item['id'] as String, item))
          .toList();
    } catch (e) {
      AppLogger.error('Error fetching categories from Supabase', e);
      throw const ServerException('Gagal memuat kategori.');
    }
  }

  @override
  Future<PaginatedProducts> getPublicProducts({
    String? categoryId,
    String? keyword,
    List<String>? conditions,
    List<String>? sizes,
    int? minPrice,
    int? maxPrice,
    String sortBy = 'latest',
    int offset = 0,
    int limit = AppConstants.catalogPageSize,
  }) async {
    try {
      var query = _supabase
          .from('products')
          .select('*, categories(name), product_images(*)');

      // Filter status available dan approved
      query = query
          .eq('status', AppConstants.statusAvailable)
          .eq('moderation_status', AppConstants.modApproved);

      if (categoryId != null &&
          categoryId.isNotEmpty &&
          categoryId != 'all' &&
          categoryId != 'semua') {
        query = query.eq('category_id', categoryId);
      }

      if (sizes != null && sizes.isNotEmpty) {
        query = query.inFilter('size', sizes);
      }

      if (minPrice != null) {
        query = query.gte('price', minPrice);
      }

      if (maxPrice != null) {
        query = query.lte('price', maxPrice);
      }

      final term = keyword?.trim();
      if (term != null && term.isNotEmpty) {
        final escapedTerm = term
            .replaceAll(r'\', r'\\')
            .replaceAll('%', r'\%')
            .replaceAll('_', r'\_');
        query = query.ilike('title', '%$escapedTerm%');
      }
      if (conditions != null && conditions.isNotEmpty) {
        query = query.inFilter('condition', conditions);
      }

      final PostgrestTransformBuilder<List<Map<String, dynamic>>> orderedQuery;
      switch (sortBy) {
        case 'price_asc':
          orderedQuery = query.order('price', ascending: true);
        case 'price_desc':
          orderedQuery = query.order('price', ascending: false);
        case 'latest':
        default:
          orderedQuery = query.order('created_at', ascending: false);
      }

      final response = await orderedQuery.range(offset, offset + limit - 1);
      final list = (response as List).cast<Map<String, dynamic>>();
      await _enrichWithPublicProfiles(list);
      final products = list
          .map((doc) => Product.fromMap(doc['id'] as String, doc))
          .toList();

      final hasMore = products.length >= limit;

      return PaginatedProducts(products: products, hasMore: hasMore);
    } catch (e, st) {
      AppLogger.error('Error in getPublicProducts Supabase', e, st);
      throw const ServerException('Gagal memuat katalog pakaian.');
    }
  }

  @override
  Future<Product?> getProductById(String id) async {
    try {
      final response = await _supabase
          .from('products')
          .select('*, categories(name), product_images(*)')
          .eq('id', id)
          .maybeSingle();

      if (response == null) return null;
      final doc = Map<String, dynamic>.from(response);
      await _enrichWithPublicProfiles([doc]);
      return Product.fromMap(id, doc);
    } catch (e, st) {
      AppLogger.error('Error fetching product by id in Supabase: $id', e, st);
      throw const ServerException('Gagal memuat detail produk.');
    }
  }

  Future<void> _enrichWithPublicProfiles(
    List<Map<String, dynamic>> docs,
  ) async {
    final missingSellerIds = docs
        .where((doc) => doc['profiles'] == null && doc['seller_id'] is String)
        .map((doc) => doc['seller_id'] as String)
        .toSet()
        .toList();
    if (missingSellerIds.isEmpty) return;

    try {
      final rows = await _supabase
          .from('public_profiles')
          .select('id, full_name, city')
          .inFilter('id', missingSellerIds);
      final byId = <String, Map<String, dynamic>>{
        for (final row in (rows as List).cast<Map<String, dynamic>>())
          if (row['id'] is String) row['id'] as String: row,
      };
      for (final doc in docs) {
        if (doc['profiles'] == null) {
          final seller = byId[doc['seller_id']];
          if (seller != null) {
            doc['profiles'] = seller;
          }
        }
      }
    } catch (_) {
      // Abaikan jika view public_profiles belum diterapkan; Product.fromMap punya fallback aman.
    }
  }
}
