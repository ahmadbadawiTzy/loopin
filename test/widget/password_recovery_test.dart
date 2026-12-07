import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:loopin/app.dart';
import 'package:loopin/features/auth/data/auth_repository.dart';
import 'package:loopin/features/auth/models/app_auth_user.dart';
import 'package:loopin/features/auth/providers/auth_provider.dart';

class _RecoveryRepository extends Fake implements AuthRepository {
  static const _user = AppAuthUser(
    uid: 'recovery-user',
    email: 'test@example.test',
  );
  String? savedPassword;

  @override
  AppAuthUser? get currentUser => _user;

  @override
  Stream<AppAuthUser?> get authStateChanges => const Stream.empty();

  @override
  Stream<String?> get passwordRecoveryChanges => Stream.value(_user.uid);

  @override
  Future<void> endPasswordRecovery() async {}

  @override
  Future<void> updateRecoveredPassword({
    required String userId,
    required String password,
  }) async {
    expect(userId, _user.uid);
    savedPassword = password;
  }
}

void main() {
  testWidgets(
    'recovery navigates to password form and validates confirmation',
    (tester) async {
      final repository = _RecoveryRepository();
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            authRepositoryProvider.overrideWithValue(repository),
            currentUserProfileProvider.overrideWith((_) => Stream.value(null)),
          ],
          child: const LoopinApp(),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Buat Kata Sandi Baru'), findsOneWidget);
      final fields = find.byType(TextFormField);
      expect(fields, findsNWidgets(2));
      await tester.enterText(fields.at(0), 'kata-sandi-baru');
      await tester.enterText(fields.at(1), 'beda');
      await tester.tap(find.text('Simpan Kata Sandi'));
      await tester.pumpAndSettle();
      expect(find.text('Konfirmasi kata sandi tidak cocok.'), findsOneWidget);
      expect(repository.savedPassword, isNull);

      await tester.enterText(fields.at(1), 'kata-sandi-baru');
      await tester.tap(find.text('Simpan Kata Sandi'));
      await tester.pumpAndSettle();
      expect(repository.savedPassword, 'kata-sandi-baru');
      expect(find.text('Kata sandi berhasil diperbarui.'), findsOneWidget);
    },
  );
}
