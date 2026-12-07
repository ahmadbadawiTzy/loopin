import 'package:supabase_flutter/supabase_flutter.dart' hide AuthException;

import '../../../core/config/supabase_config.dart';
import '../../../core/errors/app_exception.dart';
import '../../../core/logging/app_logger.dart';
import '../../../core/utils/whatsapp_helper.dart';
import '../models/seller_contact.dart';

abstract class ProfileRepository {
  Future<SellerContact?> getSellerContact(String sellerId);
  Future<void> saveSellerContact({
    required String uid,
    required String rawWhatsappNumber,
  });
}

class SupabaseProfileRepository implements ProfileRepository {
  final SupabaseClient _supabase;

  SupabaseProfileRepository({SupabaseClient? supabase})
    : _supabase = supabase ?? SupabaseConfig.client;

  @override
  Future<SellerContact?> getSellerContact(String sellerId) async {
    try {
      final response = await _supabase
          .from('seller_contacts')
          .select()
          .eq('id', sellerId)
          .maybeSingle();

      if (response == null) return null;
      return SellerContact.fromMap(
        sellerId,
        Map<String, dynamic>.from(response),
      );
    } catch (e, st) {
      AppLogger.error('Error getting seller contact from Supabase', e, st);
      throw const ServerException('Gagal mengambil kontak penjual.');
    }
  }

  @override
  Future<void> saveSellerContact({
    required String uid,
    required String rawWhatsappNumber,
  }) async {
    final currentAuthUser = _supabase.auth.currentUser;
    if (currentAuthUser == null) {
      throw const AuthException('Pengguna tidak terautentikasi.');
    }
    final targetUid = currentAuthUser.id;

    final trimmed = rawWhatsappNumber.trim();
    if (trimmed.isEmpty) {
      try {
        await _supabase.from('seller_contacts').delete().eq('id', targetUid);
        return;
      } catch (e, st) {
        AppLogger.error('Error removing seller contact in Supabase', e, st);
        throw const ServerException('Gagal menghapus nomor WhatsApp.');
      }
    }

    final normalized = WhatsAppHelper.normalizeNumber(trimmed);
    if (normalized == null) {
      throw const ValidationException(
        'Format nomor WhatsApp tidak valid. Gunakan format internasional (contoh: 08123456789).',
      );
    }

    try {
      final res = await _supabase.from('seller_contacts').upsert({
        'id': targetUid,
        'whatsapp_number': normalized,
        'updated_at': DateTime.now().toIso8601String(),
      }).select();

      if (res.isEmpty) {
        throw const ServerException(
          'Gagal menyimpan kontak WhatsApp: Tidak ada data yang diperbarui.',
        );
      }
    } catch (e, st) {
      if (e is AppException) rethrow;
      AppLogger.error('Error saving seller contact in Supabase', e, st);
      final msg = e is PostgrestException
          ? e.message
          : 'Gagal menyimpan nomor WhatsApp.';
      throw ServerException(msg);
    }
  }
}
