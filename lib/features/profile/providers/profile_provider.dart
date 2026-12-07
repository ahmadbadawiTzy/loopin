import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/profile_repository.dart';
import '../models/seller_contact.dart';

final profileRepositoryProvider = Provider<ProfileRepository>((ref) {
  return SupabaseProfileRepository();
});

final sellerContactProvider = FutureProvider.family<SellerContact?, String>((
  ref,
  sellerId,
) async {
  final repo = ref.watch(profileRepositoryProvider);
  return repo.getSellerContact(sellerId);
});

class ProfileController extends AsyncNotifier<void> {
  late final ProfileRepository _repo;

  @override
  FutureOr<void> build() {
    _repo = ref.watch(profileRepositoryProvider);
  }

  Future<void> saveWhatsappNumber({
    required String uid,
    required String rawPhone,
  }) async {
    state = const AsyncValue.loading();
    state = await AsyncValue.guard(
      () => _repo.saveSellerContact(uid: uid, rawWhatsappNumber: rawPhone),
    );
    if (state.hasError) {
      throw state.error!;
    }
    ref.invalidate(sellerContactProvider(uid));
  }
}

final profileControllerProvider =
    AsyncNotifierProvider<ProfileController, void>(ProfileController.new);
