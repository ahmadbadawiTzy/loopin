import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../auth/providers/auth_provider.dart';
import '../data/blocked_users_store.dart';

final blockedUsersStoreProvider = Provider<BlockedUsersStore>(
  (_) => BlockedUsersStore(),
);

class BlockedUsersNotifier extends Notifier<List<BlockedSeller>> {
  String? _loadedForUid;
  bool _initialized = false;

  @override
  List<BlockedSeller> build() {
    final uid = ref.watch(authStateProvider).asData?.value?.uid;
    if (!_initialized || _loadedForUid != uid) {
      _initialized = true;
      _loadedForUid = uid;
      Future.microtask(() => _reload(uid));
    }
    return const [];
  }

  Future<void> _reload(String? uid) async {
    final store = ref.read(blockedUsersStoreProvider);
    final items = await store.load(uid);
    if (_loadedForUid == uid) {
      state = items;
    }
  }

  Future<void> blockSeller({
    required String sellerId,
    required String sellerName,
  }) async {
    final uid = ref.read(authStateProvider).asData?.value?.uid;
    final store = ref.read(blockedUsersStoreProvider);
    state = await store.blockSeller(
      uid,
      sellerId: sellerId,
      sellerName: sellerName,
    );
  }

  Future<void> unblockSeller(String sellerId) async {
    final uid = ref.read(authStateProvider).asData?.value?.uid;
    final store = ref.read(blockedUsersStoreProvider);
    state = await store.unblockSeller(uid, sellerId);
  }
}

final blockedUsersProvider =
    NotifierProvider<BlockedUsersNotifier, List<BlockedSeller>>(
      BlockedUsersNotifier.new,
    );

final blockedSellerIdsProvider = Provider<Set<String>>((ref) {
  final blocked = ref.watch(blockedUsersProvider);
  return blocked.map((e) => e.sellerId).toSet();
});
