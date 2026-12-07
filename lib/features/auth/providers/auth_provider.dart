import 'dart:async';
import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/auth_repository.dart';
import '../models/app_auth_user.dart';
import '../models/user_profile.dart';

final authRepositoryProvider = Provider<AuthRepository>((ref) {
  return SupabaseAuthRepository();
});

final authStateProvider = StreamProvider<AppAuthUser?>((ref) async* {
  final repo = ref.watch(authRepositoryProvider);
  yield repo.currentUser;
  yield* repo.authStateChanges;
});

final passwordRecoveryProvider = StreamProvider<String?>((ref) {
  return ref.watch(authRepositoryProvider).passwordRecoveryChanges;
});

final currentUserProfileProvider = StreamProvider<UserProfile?>((ref) {
  final authState = ref.watch(authStateProvider);
  final user = authState.asData?.value;
  if (user == null) {
    return Stream.value(null);
  }
  final repo = ref.watch(authRepositoryProvider);
  return repo.watchUserProfile(user.uid);
});

class AuthController extends AsyncNotifier<void> {
  late final AuthRepository _authRepository;

  @override
  FutureOr<void> build() {
    _authRepository = ref.watch(authRepositoryProvider);
  }

  Future<void> signIn({required String email, required String password}) async {
    state = const AsyncValue.loading();
    state = await AsyncValue.guard(
      () => _authRepository.signIn(email: email, password: password),
    );
  }

  Future<void> signInWithGoogle() async {
    state = const AsyncValue.loading();
    state = await AsyncValue.guard(() => _authRepository.signInWithGoogle());
  }

  Future<void> register({
    required String email,
    required String password,
    required String fullName,
  }) async {
    state = const AsyncValue.loading();
    state = await AsyncValue.guard(
      () => _authRepository.register(
        email: email,
        password: password,
        fullName: fullName,
      ),
    );
  }

  Future<void> sendPasswordReset(String email) async {
    state = const AsyncValue.loading();
    state = await AsyncValue.guard(
      () => _authRepository.sendPasswordReset(email),
    );
  }

  Future<void> signOut() async {
    state = const AsyncValue.loading();
    state = await AsyncValue.guard(() => _authRepository.signOut());
  }

  Future<void> deleteAccount() async {
    state = const AsyncValue.loading();
    state = await AsyncValue.guard(() => _authRepository.deleteAccount());
    if (state.hasError) {
      throw state.error!;
    }
  }

  Future<void> updateProfile({
    required String uid,
    required String fullName,
    String? city,
    String? avatarUrl,
  }) async {
    state = const AsyncValue.loading();
    state = await AsyncValue.guard(
      () => _authRepository.updateProfile(
        uid: uid,
        fullName: fullName,
        city: city,
        avatarUrl: avatarUrl,
      ),
    );
    if (state.hasError) {
      throw state.error!;
    }
    ref.invalidate(currentUserProfileProvider);
  }

  Future<String?> uploadAvatar(File file) async {
    final user = ref.read(authStateProvider).asData?.value;
    if (user == null) return null;

    state = const AsyncValue.loading();
    String? newUrl;
    state = await AsyncValue.guard(() async {
      newUrl = await _authRepository.uploadAvatar(uid: user.uid, file: file);
    });
    if (state.hasError) throw state.error!;
    ref.invalidate(currentUserProfileProvider);
    return newUrl;
  }

  Future<void> deleteAvatar() async {
    final user = ref.read(authStateProvider).asData?.value;
    if (user == null) return;

    state = const AsyncValue.loading();
    state = await AsyncValue.guard(
      () => _authRepository.deleteAvatar(user.uid),
    );
    if (state.hasError) throw state.error!;
    ref.invalidate(currentUserProfileProvider);
  }
}

final authControllerProvider = AsyncNotifierProvider<AuthController, void>(
  AuthController.new,
);
