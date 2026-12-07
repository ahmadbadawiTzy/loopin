import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_image_compress/flutter_image_compress.dart';
import 'package:supabase_flutter/supabase_flutter.dart'
    hide AuthException, StorageException;
import 'package:supabase_flutter/supabase_flutter.dart'
    as sb
    show StorageException;
import 'package:uuid/uuid.dart';

import '../../../core/config/supabase_config.dart';
import '../../../core/constants/app_constants.dart';
import '../../../core/errors/app_exception.dart';
import '../../../core/logging/app_logger.dart';
import '../../../core/utils/keyword_generator.dart';
import '../../catalog/models/product.dart';

abstract class ProductRepository {
  Future<ProductImage> uploadPhoto({
    required File file,
    required String sellerId,
    required String productId,
    required int sortOrder,
  });
  Future<void> createProduct(Product product);
  Future<void> updateProduct(Product product, {required bool isContentChanged});
  Future<void> updateAvailabilityStatus({
    required String productId,
    required String newStatus,
  });
  Future<void> deleteProduct({
    required String productId,
    required List<ProductImage> images,
  });
  Future<List<Product>> getMyProducts(String sellerId, {String? filterStatus});
}

class SupabaseProductRepository implements ProductRepository {
  final SupabaseClient _supabase;
  final Uuid _uuid;

  SupabaseProductRepository({SupabaseClient? supabase, Uuid? uuid})
    : _supabase = supabase ?? SupabaseConfig.client,
      _uuid = uuid ?? const Uuid();

  @override
  Future<ProductImage> uploadPhoto({
    required File file,
    required String sellerId,
    required String productId,
    required int sortOrder,
  }) async {
    final activeUserId = _supabase.auth.currentUser?.id;
    if (activeUserId == null || activeUserId.isEmpty) {
      throw const AuthException(
        'Sesi login Anda telah berakhir. Silakan masuk kembali.',
      );
    }

    if (!await file.exists()) {
      throw const StorageException(
        'File foto tidak ditemukan di perangkat. Silakan pilih ulang foto.',
      );
    }

    final imageId = _uuid.v4();

    try {
      final filePath = file.absolute.path;
      Uint8List? compressedBytes;
      try {
        compressedBytes = await FlutterImageCompress.compressWithFile(
          filePath,
          minWidth: AppConstants.targetImageMaxDimension,
          minHeight: AppConstants.targetImageMaxDimension,
          quality: 85,
          format: CompressFormat.jpeg,
        );
      } catch (compressErr, compressSt) {
        AppLogger.warning(
          'FlutterImageCompress failed, falling back to raw image bytes',
          compressErr,
          compressSt,
        );
      }

      late final Uint8List uploadData;
      late final String ext;
      late final String contentType;

      if (compressedBytes != null && compressedBytes.isNotEmpty) {
        uploadData = compressedBytes;
        ext = 'jpg';
        contentType = 'image/jpeg';
      } else {
        uploadData = await file.readAsBytes();
        final lowerPath = filePath.toLowerCase();
        if (lowerPath.endsWith('.png')) {
          ext = 'png';
          contentType = 'image/png';
        } else if (lowerPath.endsWith('.webp')) {
          ext = 'webp';
          contentType = 'image/webp';
        } else {
          ext = 'jpg';
          contentType = 'image/jpeg';
        }
      }

      if (uploadData.isEmpty) {
        throw const StorageException('File foto kosong atau rusak.');
      }

      if (uploadData.length > AppConstants.maxImageFileSize) {
        throw const StorageException('Ukuran file gambar melebihi batas 5 MB.');
      }

      final storagePath = '$activeUserId/$productId/$imageId.$ext';

      await _supabase.storage
          .from('products')
          .uploadBinary(
            storagePath,
            uploadData,
            fileOptions: FileOptions(contentType: contentType, upsert: false),
          );

      final downloadUrl = _supabase.storage
          .from('products')
          .getPublicUrl(storagePath);

      return ProductImage(
        storagePath: storagePath,
        downloadUrl: downloadUrl,
        sortOrder: sortOrder,
      );
    } on AppException {
      rethrow;
    } on sb.StorageException catch (e, st) {
      AppLogger.error(
        'Supabase StorageException uploading product photo',
        e,
        st,
      );
      throw StorageException('Gagal mengunggah foto produk: ${e.message}');
    } catch (e, st) {
      AppLogger.error(
        'Error uploading product photo to Supabase Storage',
        e,
        st,
      );
      throw StorageException('Gagal mengunggah foto produk: $e');
    }
  }

  @override
  Future<void> createProduct(Product product) async {
    try {
      final sellerProfile = await _supabase
          .from('profiles')
          .select('role')
          .eq('id', product.sellerId)
          .maybeSingle();

      if (sellerProfile?['role'] == 'admin') {
        throw const PermissionException(
          'Akun Admin tidak diizinkan untuk menjual produk pakaian.',
        );
      }

      final keywords = KeywordGenerator.generateKeywords(product.title);
      final productData = <String, dynamic>{
        'id': product.id,
        'seller_id': product.sellerId,
        'category_id': product.categoryId,
        'title': product.title.trim(),
        'description': product.description.trim(),
        'price': product.price,
        'size': product.size,
        'size_notes': product.sizeNote,
        'condition': product.condition,
        'condition_notes': product.conditionNote,
        'status': AppConstants.statusAvailable,
        'moderation_status': AppConstants.modPending,
        'search_keywords': keywords,
        'created_at': DateTime.now().toIso8601String(),
        'updated_at': DateTime.now().toIso8601String(),
      };

      await _supabase.from('products').insert(productData);

      if (product.images.isNotEmpty) {
        final imagesData = product.images.map((img) {
          return {
            'product_id': product.id,
            'storage_path': img.storagePath,
            'download_url': img.downloadUrl,
            'sort_order': img.sortOrder,
            'created_at': DateTime.now().toIso8601String(),
          };
        }).toList();

        await _supabase.from('product_images').insert(imagesData);
      }
    } catch (e, st) {
      if (e is AppException) rethrow;
      AppLogger.error('Error creating product in Supabase', e, st);
      final msg = e is PostgrestException
          ? e.message
          : 'Gagal menyimpan produk pakaian.';
      throw ServerException(msg);
    }
  }

  @override
  Future<void> updateProduct(
    Product product, {
    required bool isContentChanged,
  }) async {
    try {
      final keywords = KeywordGenerator.generateKeywords(product.title);
      final updateData = <String, dynamic>{
        'category_id': product.categoryId,
        'title': product.title.trim(),
        'description': product.description.trim(),
        'price': product.price,
        'size': product.size,
        'size_notes': product.sizeNote,
        'condition': product.condition,
        'condition_notes': product.conditionNote,
        'search_keywords': keywords,
        'updated_at': DateTime.now().toIso8601String(),
      };

      if (isContentChanged) {
        updateData['moderation_status'] = AppConstants.modPending;
        updateData['moderated_by'] = null;
        updateData['moderated_at'] = null;
        updateData['moderation_reason'] = null;
      }

      await _supabase.from('products').update(updateData).eq('id', product.id);

      // Sinkronisasi foto produk di tabel product_images
      await _supabase
          .from('product_images')
          .delete()
          .eq('product_id', product.id);

      if (product.images.isNotEmpty) {
        final imagesData = product.images.map((img) {
          return {
            'product_id': product.id,
            'storage_path': img.storagePath,
            'download_url': img.downloadUrl,
            'sort_order': img.sortOrder,
            'created_at': DateTime.now().toIso8601String(),
          };
        }).toList();

        await _supabase.from('product_images').insert(imagesData);
      }
    } catch (e, st) {
      AppLogger.error('Error updating product in Supabase', e, st);
      throw const PermissionException('Gagal memperbarui data produk.');
    }
  }

  @override
  Future<void> updateAvailabilityStatus({
    required String productId,
    required String newStatus,
  }) async {
    try {
      final now = DateTime.now().toIso8601String();
      final updateData = <String, dynamic>{
        'status': newStatus,
        'updated_at': now,
        'sold_at': (newStatus == AppConstants.statusSold) ? now : null,
      };

      await _supabase.from('products').update(updateData).eq('id', productId);
    } catch (e, st) {
      AppLogger.error('Error updating availability status in Supabase', e, st);
      throw const PermissionException(
        'Gagal mengubah status ketersediaan produk.',
      );
    }
  }

  @override
  Future<void> deleteProduct({
    required String productId,
    required List<ProductImage> images,
  }) async {
    try {
      // 1. Hapus dari database (cascade menghapus product_images)
      await _supabase.from('products').delete().eq('id', productId);

      // 2. Hapus file dari Supabase Storage
      final paths = images
          .map((img) => img.storagePath)
          .where((p) => p.isNotEmpty)
          .toList();

      if (paths.isNotEmpty) {
        try {
          await _supabase.storage.from('products').remove(paths);
        } catch (e) {
          AppLogger.warning('Could not delete some product storage files', e);
        }
      }
    } catch (e, st) {
      AppLogger.error('Error deleting product in Supabase', e, st);
      throw const PermissionException('Gagal menghapus produk.');
    }
  }

  @override
  Future<List<Product>> getMyProducts(
    String sellerId, {
    String? filterStatus,
  }) async {
    try {
      var query = _supabase
          .from('products')
          .select(
            '*, profiles(full_name, city), categories(name), product_images(*)',
          )
          .eq('seller_id', sellerId);

      if (filterStatus != null && filterStatus != 'all') {
        query = query.eq('status', filterStatus);
      }

      final response = await query.order('created_at', ascending: false);
      final list = (response as List).cast<Map<String, dynamic>>();
      return list
          .map((doc) => Product.fromMap(doc['id'] as String, doc))
          .toList();
    } catch (e, st) {
      AppLogger.error('Error fetching my products in Supabase', e, st);
      throw const ServerException('Gagal memuat daftar produk Anda.');
    }
  }
}
