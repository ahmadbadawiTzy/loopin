import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/config/supabase_config.dart';
import '../../../core/errors/app_exception.dart';
import '../../../core/logging/app_logger.dart';
import '../models/report.dart';

abstract class ReportRepository {
  Future<void> submitReport(Report report);
}

class SupabaseReportRepository implements ReportRepository {
  final SupabaseClient _supabase;

  SupabaseReportRepository({SupabaseClient? supabase})
    : _supabase = supabase ?? SupabaseConfig.client;

  @override
  Future<void> submitReport(Report report) async {
    try {
      await _supabase.from('reports').insert(report.toMap());
    } catch (e, st) {
      AppLogger.error('Error submitting report to Supabase', e, st);
      throw const ServerException('Gagal mengirim laporan pengaduan.');
    }
  }
}
