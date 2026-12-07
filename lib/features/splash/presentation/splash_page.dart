import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/config/visit_history.dart';
import '../../../core/router/route_names.dart';
import '../../../core/widgets/loopin_brand.dart';
import '../../auth/providers/auth_provider.dart';
import '../../onboarding/presentation/onboarding_page.dart';

/// Halaman Splash View dengan animasi logo Loopin yang playful dan cute
class SplashPage extends ConsumerStatefulWidget {
  const SplashPage({super.key});

  @override
  ConsumerState<SplashPage> createState() => _SplashPageState();
}

class _SplashPageState extends ConsumerState<SplashPage> {
  Timer? _navigationTimer;
  bool _showOnboarding = false;

  @override
  void initState() {
    super.initState();
    _navigationTimer = Timer(const Duration(milliseconds: 1800), _continue);
  }

  Future<void> _continue() async {
    if (!mounted) return;
    final auth = ref.read(authRepositoryProvider);
    final currentUser = auth.currentUser;
    if (VisitHistory.onboardingEnabled) {
      final showOnboarding = await VisitHistory.shouldShowOnboarding(
        enabled: true,
        hasSession: currentUser != null,
      );
      if (!mounted) return;
      if (showOnboarding && currentUser == null) {
        setState(() => _showOnboarding = true);
        return;
      }
      unawaited(VisitHistory.recordVisit());
    }
    if (currentUser != null) {
      final profile = ref.read(currentUserProfileProvider).asData?.value;
      if (profile != null && profile.isAdmin && profile.isActive) {
        context.go(AppRoutes.adminDashboard);
        return;
      }
    }
    if (!mounted) return;
    context.go(AppRoutes.home);
  }

  Future<void> _completeOnboarding() async {
    await VisitHistory.recordVisit();
    if (mounted) context.go(AppRoutes.home);
  }

  @override
  void dispose() {
    _navigationTimer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_showOnboarding) {
      return OnboardingPage(onComplete: _completeOnboarding);
    }
    return const Scaffold(
      backgroundColor: Color(0xFFFFF6F6),
      body: SafeArea(
        child: Center(
          child: Padding(
            padding: EdgeInsets.symmetric(horizontal: 24),
            child: LoopinLogo(width: 272),
          ),
        ),
      ),
    );
  }
}
