import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:loopin/core/config/visit_history.dart';
import 'package:loopin/features/auth/data/auth_repository.dart';
import 'package:loopin/features/auth/models/app_auth_user.dart';
import 'package:loopin/features/auth/providers/auth_provider.dart';
import 'package:loopin/features/splash/presentation/splash_page.dart';
import 'package:shared_preferences/shared_preferences.dart';

class StartupAuth extends Fake implements AuthRepository {
  StartupAuth(this.currentUser);

  @override
  final AppAuthUser? currentUser;
}

void main() {
  for (final (name, visited, authenticated) in [
    ('fresh guest', false, false),
    ('returning guest', true, false),
    ('restored session', false, true),
  ]) {
    testWidgets('$name follows the staged startup flow', (tester) async {
      SharedPreferences.setMockInitialValues({
        if (visited) 'loopin.has_visited': true,
      });
      final auth = StartupAuth(
        authenticated
            ? const AppAuthUser(uid: 'returning', email: 'test@example.test')
            : null,
      );
      final router = GoRouter(
        initialLocation: '/splash',
        routes: [
          GoRoute(path: '/splash', builder: (_, _) => const SplashPage()),
          GoRoute(
            path: '/',
            builder: (_, _) => const Scaffold(body: Text('Beranda tujuan')),
          ),
        ],
      );
      addTearDown(router.dispose);
      await tester.pumpWidget(
        ProviderScope(
          overrides: [authRepositoryProvider.overrideWithValue(auth)],
          child: MaterialApp.router(routerConfig: router),
        ),
      );
      await tester.pump(const Duration(seconds: 2));
      await tester.pumpAndSettle();

      if (VisitHistory.onboardingEnabled && !visited && !authenticated) {
        expect(find.text('Temukan fashion preloved'), findsOneWidget);
        await tester.tap(find.text('Lewati'));
        await tester.pumpAndSettle();
        expect(await VisitHistory.hasVisited(), isTrue);
      }
      expect(find.text('Beranda tujuan'), findsOneWidget);
    });
  }
}
