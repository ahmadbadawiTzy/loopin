import 'package:shared_preferences/shared_preferences.dart';

import '../logging/app_logger.dart';

class VisitHistory {
  const VisitHistory._();

  static const onboardingEnabled = bool.fromEnvironment(
    'LOOPIN_ONBOARDING',
    defaultValue: true,
  );

  static const _key = 'loopin.has_visited';

  static Future<bool> hasVisited() async {
    final preferences = await SharedPreferences.getInstance();
    return preferences.getBool(_key) ?? false;
  }

  static Future<bool> shouldShowOnboarding({
    required bool enabled,
    required bool hasSession,
  }) async {
    if (!enabled || hasSession) return false;
    try {
      return !await hasVisited();
    } catch (error, stack) {
      AppLogger.warning('Gagal membaca riwayat kunjungan Loopin', error, stack);
      return false;
    }
  }

  static Future<void> recordVisit() async {
    try {
      final preferences = await SharedPreferences.getInstance();
      if (preferences.getBool(_key) == true) return;
      if (!await preferences.setBool(_key, true)) {
        AppLogger.warning('Gagal menyimpan riwayat kunjungan Loopin');
      }
    } catch (error, stack) {
      AppLogger.warning(
        'Gagal menyimpan riwayat kunjungan Loopin',
        error,
        stack,
      );
    }
  }
}
