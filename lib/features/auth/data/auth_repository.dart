import 'dart:io';

import 'package:flutter_image_compress/flutter_image_compress.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:supabase_flutter/supabase_flutter.dart' as sb;
import 'package:uuid/uuid.dart';

import '../../../core/config/supabase_config.dart';
import '../../../core/constants/app_constants.dart';
import '../../../core/errors/app_exception.dart';
import '../../../core/logging/app_logger.dart';
import '../models/app_auth_user.dart';
import '../models/user_profile.dart';

abstract class AuthRepository {
  Stream<AppAuthUser?> get authStateChanges;
  AppAuthUser? get currentUser;
  Stream<String?> get passwordRecoveryChanges;
  Future<void> updateRecoveredPassword({
    required String userId,
    required String password,
  });
  Future<void> endPasswordRecovery();
  Future<UserProfile> signIn({required String email, required String password});
  Future<UserProfile> signInWithGoogle();
  Future<UserProfile> register({
    required String email,
    required String password,
    required String fullName,
  });
  Future<void> sendPasswordReset(String email);
  Future<void> signOut();
  Future<void> deleteAccount();
  Future<UserProfile?> getUserProfile(String uid);
  Stream<UserProfile?> watchUserProfile(String uid);
  Future<void> updateProfile({
    required String uid,
    required String fullName,
    String? city,
    String? avatarUrl,
  });
  Future<String> uploadAvatar({required String uid, required File file});
  Future<void> deleteAvatar(String uid);
}

class SupabaseAuthRepository implements AuthRepository {
  final sb.SupabaseClient _supabase;
  final GoogleSignIn _googleSignIn;
  final Uuid _uuid;

  SupabaseAuthRepository({
    sb.SupabaseClient? supabase,
    GoogleSignIn? googleSignIn,
    Uuid? uuid,
  }) : _supabase = supabase ?? SupabaseConfig.client,
       _googleSignIn =
           googleSignIn ??
           GoogleSignIn(
             serverClientId: '282764822203-ju3nmuqkijfp0vkpbdht96eqkan8a76b.apps.googleusercontent.com',
           ),
       _uuid = uuid ?? const Uuid();

  @override
  Stream<AppAuthUser?> get authStateChanges {
    return _supabase.auth.onAuthStateChange.map((data) {
      final user = data.session?.user;
      if (user == null) return null;
      return AppAuthUser(uid: user.id, email: user.email ?? '');
    });
  }

  @override
  Stream<String?> get passwordRecoveryChanges => _supabase
      .auth
      .onAuthStateChange
      .where(
        (state) =>
            state.event == sb.AuthChangeEvent.passwordRecovery ||
            state.event == sb.AuthChangeEvent.signedIn ||
            state.event == sb.AuthChangeEvent.signedOut,
      )
      .map(
        (state) => state.event == sb.AuthChangeEvent.passwordRecovery
            ? state.session?.user.id
            : null,
      )
      .distinct();

  @override
  Future<void> updateRecoveredPassword({
    required String userId,
    required String password,
  }) async {
    if (_supabase.auth.currentUser?.id != userId) {
      throw const AuthException('Sesi pemulihan sudah berakhir.');
    }
    try {
      await _supabase.auth.updateUser(sb.UserAttributes(password: password));
    } on sb.AuthException catch (error) {
      throw AuthException(error.message);
    }
  }

  @override
  Future<void> endPasswordRecovery() =>
      _supabase.auth.signOut(scope: sb.SignOutScope.local);

  @override
  AppAuthUser? get currentUser {
    final user = _supabase.auth.currentUser;
    if (user == null) return null;
    return AppAuthUser(uid: user.id, email: user.email ?? '');
  }

  @override
  Future<UserProfile> signIn({
    required String email,
    required String password,
  }) async {
    try {
      final res = await _supabase.auth.signInWithPassword(
        email: email.trim(),
        password: password,
      );
      final user = res.user;
      if (user == null) {
        throw const AuthException('Gagal masuk ke akun.');
      }

      var profile = await getUserProfile(user.id);
      if (profile == null) {
        final now = DateTime.now();
        profile = UserProfile(
          uid: user.id,
          fullName: email.split('@').first,
          email: user.email ?? email,
          role: AppConstants.roleUser,
          accountStatus: AppConstants.accountActive,
          createdAt: now,
          updatedAt: now,
        );
        await _supabase.from('profiles').upsert(profile.toMap());
      }

      if (profile.isSuspended) {
        await signOut();
        throw PermissionException(
          'Akun Anda telah ditangguhkan. Alasan: ${profile.statusReason ?? "Pelanggaran aturan komunitas"}.',
        );
      }

      return profile;
    } on sb.AuthException catch (e) {
      AppLogger.error('Supabase AuthException during signIn', e);
      throw AuthException(e.message);
    } on AppException {
      rethrow;
    } catch (e, st) {
      AppLogger.error('Unexpected error during signIn', e, st);
      throw const ServerException('Gagal masuk ke sistem.');
    }
  }

  @override
  Future<UserProfile> signInWithGoogle() async {
    try {
      final googleUser = await _googleSignIn.signIn();
      if (googleUser == null) {
        throw const AuthException('Proses masuk dengan Google dibatalkan.');
      }

      final googleAuth = await googleUser.authentication;
      final idToken = googleAuth.idToken;
      final accessToken = googleAuth.accessToken;

      if (idToken == null) {
        throw const AuthException('Gagal mendapatkan ID token dari Google.');
      }

      final res = await _supabase.auth.signInWithIdToken(
        provider: sb.OAuthProvider.google,
        idToken: idToken,
        accessToken: accessToken,
      );

      final user = res.user;
      if (user == null) {
        throw const AuthException('Gagal memvalidasi sesi dengan Supabase.');
      }

      var profile = await getUserProfile(user.id);
      if (profile == null) {
        final now = DateTime.now();
        final name = (googleUser.displayName?.trim().isNotEmpty == true)
            ? googleUser.displayName!.trim()
            : 'Pengguna Google';
        profile = UserProfile(
          uid: user.id,
          fullName: name,
          email: user.email ?? googleUser.email,
          avatarUrl: googleUser.photoUrl,
          role: AppConstants.roleUser,
          accountStatus: AppConstants.accountActive,
          createdAt: now,
          updatedAt: now,
        );

        await _supabase.from('profiles').upsert(profile.toMap());
      } else if (profile.isSuspended) {
        await signOut();
        throw const PermissionException(
          'Akun Anda telah ditangguhkan oleh admin. Silakan hubungi pengelola Loopin.',
        );
      }

      return profile;
    } on sb.AuthException catch (e) {
      AppLogger.error('Supabase AuthException during signInWithGoogle', e);
      throw AuthException(e.message);
    } on AppException {
      rethrow;
    } catch (e, st) {
      AppLogger.error('Unexpected error during signInWithGoogle', e, st);
      throw const ServerException(
        'Terjadi kesalahan saat masuk dengan Google.',
      );
    }
  }

  @override
  Future<UserProfile> register({
    required String email,
    required String password,
    required String fullName,
  }) async {
    try {
      final trimmedEmail = email.trim();
      final trimmedName = fullName.trim();

      final res = await _supabase.auth.signUp(
        email: trimmedEmail,
        password: password,
        data: {'full_name': trimmedName},
      );

      final user = res.user;
      if (user == null) {
        throw const AuthException('Gagal mendaftarkan akun.');
      }

      final now = DateTime.now();
      final newProfile = UserProfile(
        uid: user.id,
        fullName: trimmedName,
        email: trimmedEmail,
        role: AppConstants.roleUser,
        accountStatus: AppConstants.accountActive,
        createdAt: now,
        updatedAt: now,
      );

      if (res.session != null) {
        final existingProfile = await getUserProfile(user.id);
        if (existingProfile != null) return existingProfile;
        await _supabase
            .from('profiles')
            .upsert(
              newProfile.toMap(),
              onConflict: 'id',
              ignoreDuplicates: true,
            );
      }
      return newProfile;
    } on sb.AuthException catch (e) {
      AppLogger.error('Supabase AuthException during register', e);
      throw AuthException(e.message);
    } on AppException {
      rethrow;
    } catch (e, st) {
      AppLogger.error('Unexpected error during register', e, st);
      throw const ServerException('Gagal mendaftarkan akun.');
    }
  }

  @override
  Future<void> sendPasswordReset(String email) async {
    try {
      await _supabase.auth.resetPasswordForEmail(
        email.trim(),
        redirectTo: SupabaseConfig.passwordRecoveryRedirect,
      );
    } on sb.AuthException catch (e) {
      AppLogger.warning('Supabase AuthException during reset', e);
      throw AuthException(e.message);
    } catch (e) {
      AppLogger.error('Unexpected error during password reset', e);
      throw const ServerException('Gagal mengirim tautan reset password.');
    }
  }

  @override
  Future<void> signOut() async {
    try {
      await _supabase.auth.signOut();
      if (await _googleSignIn.isSignedIn()) {
        await _googleSignIn.signOut();
      }
    } catch (e, st) {
      AppLogger.error('Error during signOut', e, st);
      throw const AuthException('Gagal keluar dari akun.');
    }
  }

  @override
  Future<void> deleteAccount() async {
    final session = _supabase.auth.currentSession;
    if (session == null) {
      throw const AuthException(
        'Sesi Anda tidak ditemukan. Silakan masuk ulang.',
      );
    }

    try {
      final response = await _supabase.functions.invoke('delete-account');
      if (response.status != 200) {
        final data = response.data;
        final map = data is Map
            ? Map<String, dynamic>.from(data)
            : const <String, dynamic>{};
        final code = map['code'] as String?;
        final message =
            map['message'] as String? ?? 'Penghapusan akun gagal diproses.';
        if (code == 'active_orders_exist') {
          throw PermissionException(message, code);
        }
        if (response.status == 401 || code == 'unauthorized') {
          throw AuthException(message);
        }
        throw ServerException(message, code);
      }

      await signOut();
    } on sb.FunctionException catch (e, st) {
      AppLogger.error('FunctionException during deleteAccount', e, st);
      final details = e.details;
      final map = details is Map
          ? Map<String, dynamic>.from(details)
          : const <String, dynamic>{};
      final code = map['code'] as String?;
      final message =
          map['message'] as String? ?? 'Penghapusan akun gagal diproses.';
      if (e.status == 409 || code == 'active_orders_exist') {
        throw PermissionException(message, code);
      }
      if (e.status == 401 || code == 'unauthorized') {
        throw AuthException(message);
      }
      throw ServerException(message, code);
    } on AppException {
      rethrow;
    } catch (e, st) {
      AppLogger.error('Unexpected error during deleteAccount', e, st);
      throw const ServerException('Gagal menghapus akun. Silakan coba lagi.');
    }
  }

  @override
  Future<UserProfile?> getUserProfile(String uid) async {
    try {
      final data = await _supabase
          .from('profiles')
          .select()
          .eq('id', uid)
          .maybeSingle();

      if (data == null) {
        final currentAuth = _supabase.auth.currentUser;
        if (currentAuth != null && currentAuth.id == uid) {
          final fallbackName =
              currentAuth.userMetadata?['full_name'] as String? ??
              currentAuth.email?.split('@').first ??
              'User';
          final newProfileData = {
            'id': uid,
            'email': currentAuth.email ?? '',
            'full_name': fallbackName,
            'avatar_url': currentAuth.userMetadata?['avatar_url'] as String?,
            'role': 'user',
            'account_status': 'active',
          };
          await _supabase.from('profiles').upsert(newProfileData);
          return UserProfile.fromMap(uid, newProfileData);
        }
        return null;
      }
      return UserProfile.fromMap(uid, data);
    } catch (e, st) {
      AppLogger.error('Error getting user profile: $uid', e, st);
      throw const ServerException('Gagal memuat profil pengguna.');
    }
  }

  @override
  Stream<UserProfile?> watchUserProfile(String uid) async* {
    UserProfile? current = await getUserProfile(uid);
    if (current != null) {
      yield current;
    }

    try {
      final stream = _supabase
          .from('profiles')
          .stream(primaryKey: ['id'])
          .eq('id', uid)
          .map((list) {
            if (list.isEmpty) return current;
            current = UserProfile.fromMap(uid, list.first);
            return current;
          })
          .handleError((Object error, StackTrace stackTrace) {
            AppLogger.error(
              'Realtime watchUserProfile error (fallback to cached profile)',
              error,
            );
            return current;
          });

      yield* stream;
    } catch (e) {
      AppLogger.error('Failed to initialize profile realtime stream', e);
      if (current != null) yield current;
    }
  }

  @override
  Future<void> updateProfile({
    required String uid,
    required String fullName,
    String? city,
    String? avatarUrl,
  }) async {
    final currentAuthUser = _supabase.auth.currentUser;
    if (currentAuthUser == null) {
      throw const AuthException('Pengguna tidak terautentikasi.');
    }
    final targetUid = currentAuthUser.id;

    try {
      final updateData = <String, dynamic>{
        'full_name': fullName.trim(),
        'updated_at': DateTime.now().toIso8601String(),
      };
      if (city != null) {
        updateData['city'] = city.trim();
      }
      if (avatarUrl != null) {
        updateData['avatar_url'] = avatarUrl;
      }

      final res = await _supabase
          .from('profiles')
          .update(updateData)
          .eq('id', targetUid)
          .select();

      if (res.isEmpty) {
        throw const ServerException(
          'Gagal memperbarui profil: Data profil tidak ditemukan.',
        );
      }

      try {
        final authData = <String, dynamic>{'full_name': fullName.trim()};
        if (avatarUrl != null) {
          authData['avatar_url'] = avatarUrl;
        }
        await _supabase.auth.updateUser(sb.UserAttributes(data: authData));
      } catch (authErr) {
        AppLogger.warning('Auth metadata update skipped/failed: $authErr');
      }
    } catch (e, st) {
      if (e is AppException) rethrow;
      AppLogger.error('Error updating profile in Supabase', e, st);
      final msg = e is sb.PostgrestException
          ? e.message
          : 'Gagal memperbarui profil.';
      throw ServerException(msg);
    }
  }

  @override
  Future<String> uploadAvatar({required String uid, required File file}) async {
    try {
      final imageId = _uuid.v4();
      final storagePath = '$uid/$imageId.jpg';

      final filePath = file.absolute.path;
      final compressedBytes = await FlutterImageCompress.compressWithFile(
        filePath,
        minWidth: 800,
        minHeight: 800,
        quality: 85,
        format: CompressFormat.jpeg,
      );

      final uploadBytes = compressedBytes ?? await file.readAsBytes();

      if (uploadBytes.length > AppConstants.maxImageFileSize) {
        throw const StorageException('Ukuran foto profil melebihi batas 5 MB.');
      }

      await _supabase.storage
          .from('avatars')
          .uploadBinary(
            storagePath,
            uploadBytes,
            fileOptions: const sb.FileOptions(
              contentType: 'image/jpeg',
              upsert: true,
            ),
          );

      final publicUrl = _supabase.storage
          .from('avatars')
          .getPublicUrl(storagePath);

      await updateProfile(
        uid: uid,
        fullName: (await getUserProfile(uid))?.fullName ?? 'Pengguna Loopin',
        avatarUrl: publicUrl,
      );

      return publicUrl;
    } on AppException {
      rethrow;
    } catch (e) {
      AppLogger.error('Error uploading avatar to Supabase Storage', e);
      throw const StorageException('Gagal mengunggah foto profil.');
    }
  }

  @override
  Future<void> deleteAvatar(String uid) async {
    try {
      final currentProfile = await getUserProfile(uid);
      final oldUrl = currentProfile?.avatarUrl;

      await _supabase
          .from('profiles')
          .update({
            'avatar_url': null,
            'updated_at': DateTime.now().toIso8601String(),
          })
          .eq('id', uid);

      if (oldUrl != null && oldUrl.contains('/avatars/')) {
        final pathPart = oldUrl.split('/avatars/').last.split('?').first;
        try {
          await _supabase.storage.from('avatars').remove([pathPart]);
        } catch (_) {}
      }
    } catch (e) {
      AppLogger.error('Error deleting avatar from Supabase Storage', e);
      throw const StorageException('Gagal menghapus foto profil.');
    }
  }
}
