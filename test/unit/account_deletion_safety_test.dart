import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:loopin/core/errors/app_exception.dart';
import 'package:loopin/features/auth/data/auth_repository.dart';
import 'package:loopin/features/auth/models/app_auth_user.dart';
import 'package:loopin/features/auth/models/user_profile.dart';
import 'package:loopin/features/auth/providers/auth_provider.dart';
import 'package:supabase_flutter/supabase_flutter.dart' show SupabaseClient;

class _FakeAuthRepository implements AuthRepository {
  int deleteCalls = 0;
  bool signOutCalled = false;
  Exception? nextError;

  @override
  Stream<AppAuthUser?> get authStateChanges => const Stream.empty();

  @override
  AppAuthUser? get currentUser => null;

  @override
  Future<void> deleteAccount() async {
    deleteCalls++;
    if (nextError != null) {
      throw nextError!;
    }
    signOutCalled = true;
  }

  @override
  Future<void> deleteAvatar(String uid) async {}

  @override
  Future<UserProfile?> getUserProfile(String uid) async => null;

  @override
  Future<UserProfile> register({
    required String email,
    required String password,
    required String fullName,
  }) => throw UnimplementedError();

  @override
  Stream<String?> get passwordRecoveryChanges => const Stream.empty();

  @override
  Future<void> updateRecoveredPassword({
    required String userId,
    required String password,
  }) => throw UnimplementedError();

  @override
  Future<void> endPasswordRecovery() => throw UnimplementedError();

  @override
  Future<void> sendPasswordReset(String email) async {}

  @override
  Future<UserProfile> signIn({
    required String email,
    required String password,
  }) => throw UnimplementedError();

  @override
  Future<UserProfile> signInWithGoogle() => throw UnimplementedError();

  @override
  Future<void> signOut() async {
    signOutCalled = true;
  }

  @override
  Future<void> updateProfile({
    required String uid,
    required String fullName,
    String? city,
    String? avatarUrl,
  }) async {}

  @override
  Future<String> uploadAvatar({required String uid, required File file}) =>
      throw UnimplementedError();

  @override
  Stream<UserProfile?> watchUserProfile(String uid) => const Stream.empty();
}

void main() {
  test('deleteAccount rejects unauthenticated call without session', () async {
    final client = SupabaseClient('http://127.0.0.1:1', 'test-only');
    addTearDown(client.dispose);
    final repository = SupabaseAuthRepository(supabase: client);

    await expectLater(
      repository.deleteAccount(),
      throwsA(isA<AuthException>()),
    );
  });

  test('AuthController.deleteAccount propagates active_orders_exist and allows retry to succeed', () async {
    final fakeRepo = _FakeAuthRepository()
      ..nextError = const PermissionException(
        'Masih ada pesanan aktif.',
        'active_orders_exist',
      );

    final container = ProviderContainer(
      overrides: [authRepositoryProvider.overrideWithValue(fakeRepo)],
    );
    addTearDown(container.dispose);

    await expectLater(
      container.read(authControllerProvider.notifier).deleteAccount(),
      throwsA(
        isA<PermissionException>().having(
          (e) => e.code,
          'code',
          'active_orders_exist',
        ),
      ),
    );
    expect(fakeRepo.signOutCalled, isFalse);
    expect(fakeRepo.deleteCalls, 1);

    // Simulasikan retry setelah pesanan aktif diselesaikan
    fakeRepo.nextError = null;
    await container.read(authControllerProvider.notifier).deleteAccount();
    expect(fakeRepo.deleteCalls, 2);
    expect(fakeRepo.signOutCalled, isTrue);
  });
}
