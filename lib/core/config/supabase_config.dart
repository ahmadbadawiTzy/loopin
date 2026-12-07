import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../logging/app_logger.dart';

/// Konfigurasi dan inisialisasi resmi Supabase untuk Loopin.
class SupabaseConfig {
  const SupabaseConfig._();

  static const String supabaseUrl = 'https://jgstolvsgjriamhffazx.supabase.co';
  static const String supabasePublishableKey =
      'sb_publishable_WYsIisVOdPA1Q8dpOCInQQ_G7YJ-R62';

  static String get passwordRecoveryRedirect {
    if (kIsWeb) {
      final base = Uri.base;
      return Uri(
        scheme: base.scheme,
        host: base.host,
        port: base.hasPort ? base.port : null,
        path: base.path,
      ).toString();
    }
    return 'id.loopin.app://auth-callback';
  }

  /// Client Supabase aktif
  static SupabaseClient get client => Supabase.instance.client;

  /// Inisialisasi Supabase Flutter SDK
  static Future<bool> initialize() async {
    try {
      await Supabase.initialize(
        url: supabaseUrl,
        publishableKey: supabasePublishableKey,
      );
      AppLogger.info('Supabase client berhasil diinisialisasi');
      return true;
    } catch (e, stack) {
      AppLogger.error('Inisialisasi Supabase gagal: $e', e, stack);
      return false;
    }
  }
}
