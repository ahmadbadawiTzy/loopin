import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/date_symbol_data_local.dart';

import 'app.dart';
import 'core/config/supabase_config.dart';
import 'core/config/visit_history.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await initializeDateFormatting('id_ID');
  await SupabaseConfig.initialize();

  runApp(const ProviderScope(child: LoopinApp()));
  if (!VisitHistory.onboardingEnabled) {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      unawaited(VisitHistory.recordVisit());
    });
  }
}
