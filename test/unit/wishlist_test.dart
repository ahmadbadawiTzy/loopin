import 'package:flutter_test/flutter_test.dart';
import 'package:loopin/features/wishlist/wishlist_store.dart';

class MemoryWishlist implements WishlistRepository {
  final rows = <String, Set<String>>{};
  bool fail = false;

  @override
  Future<List<WishlistEntry>> load(String userId) async => [
    for (final id in rows[userId] ?? <String>{}) WishlistEntry(id, null),
  ];

  @override
  Future<void> setSaved(String userId, String id, bool saved) async {
    if (fail) throw StateError('Offline');
    final ids = rows.putIfAbsent(userId, () => {});
    saved ? ids.add(id) : ids.remove(id);
  }
}

void main() {
  test('saves once, reloads per account, and persists removal', () async {
    final repo = MemoryWishlist();
    final store = WishlistStore(repo, 'buyer');
    await store.reload();
    await Future.wait([
      store.setSaved('coat', true),
      store.setSaved('coat', true),
    ]);
    expect(store.entries.single.id, 'coat');
    final reopened = WishlistStore(repo, 'buyer');
    await reopened.reload();
    expect(reopened.entries.single.id, 'coat');
    final other = WishlistStore(repo, 'other');
    await other.reload();
    expect(other.entries, isEmpty);
    await reopened.setSaved('coat', false);
    await store.reload();
    expect(store.entries, isEmpty);
  });

  test('failed save leaves confirmed state unchanged', () async {
    final repo = MemoryWishlist()..fail = true;
    final store = WishlistStore(repo, 'buyer');
    await store.reload();
    await expectLater(store.setSaved('coat', true), throwsStateError);
    expect(store.entries, isEmpty);
    expect(store.pending('coat'), isFalse);
  });
}
