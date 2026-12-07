import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:uuid/uuid.dart';

import '../../../core/config/supabase_config.dart';
import '../../../core/errors/app_exception.dart';
import '../../auth/providers/auth_provider.dart';
import '../models/seller_payment_method.dart';

class SellerProfile {
  final String id;
  final String storeName;
  final String? storeDescription;
  final String? storeAvatarUrl;
  final String? contactPhone;
  final String originAddress;
  final String? originCity;
  final String? payoutBankName;
  final String? payoutAccountNumber;
  final String? payoutAccountHolder;
  final bool isActive;
  final double ratingAvg;
  final int ratingCount;

  const SellerProfile({
    required this.id,
    required this.storeName,
    this.storeDescription,
    this.storeAvatarUrl,
    this.contactPhone,
    required this.originAddress,
    this.originCity,
    this.payoutBankName,
    this.payoutAccountNumber,
    this.payoutAccountHolder,
    this.isActive = true,
    this.ratingAvg = 0,
    this.ratingCount = 0,
  });

  factory SellerProfile.fromMap(Map<String, dynamic> m) => SellerProfile(
    id: m['id'] as String,
    storeName: m['store_name'] as String,
    storeDescription: m['store_description'] as String?,
    storeAvatarUrl: m['store_avatar_url'] as String?,
    contactPhone: m['contact_phone'] as String?,
    originAddress: m['origin_address'] as String,
    originCity: m['origin_city'] as String?,
    payoutBankName: m['payout_bank_name'] as String?,
    payoutAccountNumber: m['payout_account_number'] as String?,
    payoutAccountHolder: m['payout_account_holder'] as String?,
    isActive: (m['is_active'] as bool?) ?? true,
    ratingAvg: (m['rating_avg'] as num?)?.toDouble() ?? 0,
    ratingCount: (m['rating_count'] as num?)?.toInt() ?? 0,
  );
}

class SellerRepository {
  final SupabaseClient _supabase;

  SellerRepository({SupabaseClient? supabase})
    : _supabase = supabase ?? SupabaseConfig.client;

  Future<SellerProfile?> getSellerProfile(String sellerId) async {
    final row = await _supabase
        .from('seller_profiles')
        .select()
        .eq('id', sellerId)
        .maybeSingle();
    if (row == null) return null;
    return SellerProfile.fromMap(row);
  }

  Future<void> upsertSellerProfile({
    required String sellerId,
    required String storeName,
    String? storeDescription,
    String? contactPhone,
    required String originAddress,
    String? originCity,
    String? payoutBankName,
    String? payoutAccountNumber,
    String? payoutAccountHolder,
  }) async {
    try {
      await _supabase.from('seller_profiles').upsert({
        'id': sellerId,
        'store_name': storeName.trim(),
        'store_description': storeDescription?.trim(),
        'contact_phone': contactPhone?.trim(),
        'origin_address': originAddress.trim(),
        'origin_city': originCity?.trim(),
        'payout_bank_name': payoutBankName?.trim(),
        'payout_account_number': payoutAccountNumber?.trim(),
        'payout_account_holder': payoutAccountHolder?.trim(),
        'updated_at': DateTime.now().toIso8601String(),
      });
    } catch (e) {
      throw ServerException('Gagal menyimpan profil toko: $e');
    }
  }

  Future<List<SellerPaymentMethod>> getSellerPaymentMethods(
    String sellerId, {
    bool activeOnly = false,
  }) async {
    var query = _supabase
        .from('seller_payment_methods')
        .select()
        .eq('seller_id', sellerId);
    if (activeOnly) {
      query = query.eq('is_active', true);
    }
    final rows = await query
        .order('sort_order', ascending: true)
        .order('created_at', ascending: true);
    return (rows as List)
        .map(
          (m) =>
              SellerPaymentMethod.fromMap(Map<String, dynamic>.from(m as Map)),
        )
        .toList();
  }

  Future<String> uploadQrisImage({
    required String sellerId,
    required File file,
  }) async {
    if (!await file.exists()) {
      throw const ServerException('File gambar QRIS tidak ditemukan.');
    }
    final bytes = await file.readAsBytes();
    if (bytes.isEmpty || bytes.length > 5 * 1024 * 1024) {
      throw const ServerException(
        'Ukuran gambar QRIS harus antara 1B hingga 5 MB.',
      );
    }
    final lower = file.path.toLowerCase();
    final ext = lower.endsWith('.png')
        ? 'png'
        : lower.endsWith('.webp')
        ? 'webp'
        : 'jpg';
    final contentType = ext == 'png'
        ? 'image/png'
        : ext == 'webp'
        ? 'image/webp'
        : 'image/jpeg';
    final path = '$sellerId/${const Uuid().v4()}.$ext';
    await _supabase.storage
        .from('seller-qris')
        .uploadBinary(
          path,
          bytes,
          fileOptions: FileOptions(contentType: contentType, upsert: false),
        );
    return path;
  }

  Future<String?> getQrisSignedUrl(String? path) async {
    if (path == null || path.isEmpty) return null;
    try {
      return await _supabase.storage
          .from('seller-qris')
          .createSignedUrl(path, 3600);
    } catch (_) {
      return null;
    }
  }

  Future<void> savePaymentMethod({
    String? id,
    required String sellerId,
    required String methodType,
    required String methodName,
    String? bankName,
    String? accountNumber,
    String? accountHolder,
    String? qrisImagePath,
    String? instructions,
    bool isActive = true,
    int sortOrder = 0,
  }) async {
    try {
      final payload = <String, dynamic>{
        'seller_id': sellerId,
        'method_type': methodType,
        'method_name': methodName.trim(),
        'bank_name': bankName?.trim().isEmpty == true ? null : bankName?.trim(),
        'account_number': accountNumber?.trim().isEmpty == true
            ? null
            : accountNumber?.trim(),
        'account_holder': accountHolder?.trim().isEmpty == true
            ? null
            : accountHolder?.trim(),
        'qris_image_path': qrisImagePath,
        'instructions': instructions?.trim().isEmpty == true
            ? null
            : instructions?.trim(),
        'is_active': isActive,
        'sort_order': sortOrder,
        'updated_at': DateTime.now().toIso8601String(),
      };
      if (id != null && id.isNotEmpty) {
        await _supabase
            .from('seller_payment_methods')
            .update(payload)
            .eq('id', id)
            .eq('seller_id', sellerId);
      } else {
        await _supabase.from('seller_payment_methods').insert(payload);
      }
    } on PostgrestException catch (e) {
      throw ServerException(e.message);
    } catch (e) {
      throw ServerException('Gagal menyimpan metode pembayaran: $e');
    }
  }

  Future<void> togglePaymentMethod({
    required String id,
    required String sellerId,
    required bool isActive,
  }) async {
    try {
      await _supabase
          .from('seller_payment_methods')
          .update({
            'is_active': isActive,
            'updated_at': DateTime.now().toIso8601String(),
          })
          .eq('id', id)
          .eq('seller_id', sellerId);
    } on PostgrestException catch (e) {
      throw ServerException(e.message);
    }
  }

  Future<void> deletePaymentMethod({
    required String id,
    required String sellerId,
  }) async {
    try {
      await _supabase
          .from('seller_payment_methods')
          .delete()
          .eq('id', id)
          .eq('seller_id', sellerId);
    } on PostgrestException catch (e) {
      throw ServerException(e.message);
    }
  }
}

final sellerRepositoryProvider = Provider<SellerRepository>(
  (ref) => SellerRepository(),
);

final mySellerProfileProvider = FutureProvider.autoDispose<SellerProfile?>((
  ref,
) async {
  final user = ref.watch(authStateProvider).asData?.value;
  if (user == null) return null;
  return ref.watch(sellerRepositoryProvider).getSellerProfile(user.uid);
});

final myPaymentMethodsProvider =
    FutureProvider.autoDispose<List<SellerPaymentMethod>>((ref) async {
      final user = ref.watch(authStateProvider).asData?.value;
      if (user == null) return const [];
      return ref
          .watch(sellerRepositoryProvider)
          .getSellerPaymentMethods(user.uid);
    });

final sellerActivePaymentMethodsProvider = FutureProvider.autoDispose
    .family<List<SellerPaymentMethod>, String>((ref, sellerId) async {
      if (sellerId.isEmpty) return const [];
      return ref
          .watch(sellerRepositoryProvider)
          .getSellerPaymentMethods(sellerId, activeOnly: true);
    });
