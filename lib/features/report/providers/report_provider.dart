import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/report_repository.dart';
import '../models/report.dart';

final reportRepositoryProvider = Provider<ReportRepository>((ref) {
  return SupabaseReportRepository();
});

class ReportController extends AsyncNotifier<void> {
  late final ReportRepository _repo;

  @override
  FutureOr<void> build() {
    _repo = ref.watch(reportRepositoryProvider);
  }

  Future<void> submitReport(Report report) async {
    state = const AsyncValue.loading();
    state = await AsyncValue.guard(() => _repo.submitReport(report));
    if (state.hasError) {
      throw state.error!;
    }
  }
}

final reportControllerProvider = AsyncNotifierProvider<ReportController, void>(
  ReportController.new,
);
