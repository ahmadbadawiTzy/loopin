import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:loopin/core/errors/app_exception.dart';
import 'package:loopin/features/auth/data/auth_repository.dart';
import 'package:loopin/features/auth/models/app_auth_user.dart';
import 'package:loopin/features/auth/models/user_profile.dart';
import 'package:loopin/features/auth/providers/auth_provider.dart';
import 'package:loopin/features/catalog/models/product.dart';
import 'package:loopin/features/catalog/presentation/product_detail_page.dart';
import 'package:loopin/features/catalog/providers/catalog_provider.dart';
import 'package:loopin/features/profile/models/seller_contact.dart';
import 'package:loopin/features/profile/presentation/profile_page.dart';
import 'package:loopin/features/profile/providers/profile_provider.dart';
import 'package:loopin/features/report/providers/blocked_users_provider.dart';
import 'package:loopin/features/wishlist/wishlist_provider.dart';
import 'package:loopin/features/wishlist/wishlist_store.dart';
import 'package:loopin/features/wishlist/wishlist_widgets.dart';
import 'package:shared_preferences/shared_preferences.dart';

Product _sampleProduct(String id, String sellerId, String title) {
  final now = DateTime(2026, 12, 1);
  return Product(
    id: id,
    sellerId: sellerId,
    sellerName: 'Penjual $sellerId',
    title: title,
    description: 'Deskripsi $title',
    categoryId: 'top',
    categoryName: 'Atasan',
    price: 90000,
    size: 'M',
    condition: 'good',
    status: 'available',
    moderationStatus: 'approved',
    images: const [],
    searchKeywords: const [],
    createdAt: now,
    updatedAt: now,
  );
}

class _FakeWishlistRepository implements WishlistRepository {
  _FakeWishlistRepository(this.entries);
  final List<WishlistEntry> entries;

  @override
  Future<List<WishlistEntry>> load(String userId) async => entries;

  @override
  Future<void> setSaved(String userId, String id, bool saved) async {}
}

class _StubAuthRepository implements AuthRepository {
  bool deleteCalled = false;
  Exception? deleteError;

  @override
  Stream<AppAuthUser?> get authStateChanges => const Stream.empty();

  @override
  AppAuthUser? get currentUser =>
      const AppAuthUser(uid: 'u1', email: 'u1@example.com');

  @override
  Future<void> deleteAccount() async {
    deleteCalled = true;
    if (deleteError != null) throw deleteError!;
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
  Future<void> signOut() async {}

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
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  testWidgets(
    'ProductDetailPage hides product from blocked seller and allows unblocking',
    (tester) async {
      final product = _sampleProduct('prod-1', 'seller-blocked', 'Jaket Jeans');

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            productDetailProvider('prod-1')
                .overrideWith((ref) async => product),
            wishlistRepositoryProvider.overrideWithValue(
              _FakeWishlistRepository(const []),
            ),
            currentUserProfileProvider.overrideWith(
              (ref) => Stream.value(null),
            ),
            authStateProvider.overrideWith(
              (ref) => Stream.value(
                const AppAuthUser(uid: 'buyer-1', email: 'buyer@test.com'),
              ),
            ),
          ],
          child: const MaterialApp(
            home: ProductDetailPage(productId: 'prod-1'),
          ),
        ),
      );
      await tester.pumpAndSettle();

      final container = ProviderScope.containerOf(
        tester.element(find.byType(ProductDetailPage)),
      );
      await container
          .read(blockedUsersProvider.notifier)
          .blockSeller(sellerId: 'seller-blocked', sellerName: 'Penjual X');
      await tester.pumpAndSettle();

      expect(find.text('Buka Blokir Penjual'), findsOneWidget);
      expect(find.text('Jaket Jeans'), findsNothing);

      await tester.tap(find.text('Buka Blokir Penjual'));
      await tester.pumpAndSettle();

      expect(find.text('Jaket Jeans'), findsOneWidget);
    },
  );

  testWidgets('WishlistPage filters out products from blocked sellers', (
    tester,
  ) async {
    final entries = [
      WishlistEntry('p1', _sampleProduct('p1', 'seller-1', 'Baju Satu')),
      WishlistEntry('p2', _sampleProduct('p2', 'seller-2', 'Baju Dua')),
    ];

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          wishlistAccountProvider.overrideWithValue('buyer-1'),
          wishlistRepositoryProvider.overrideWithValue(
            _FakeWishlistRepository(entries),
          ),
          authStateProvider.overrideWith(
            (ref) => Stream.value(
              const AppAuthUser(uid: 'buyer-1', email: 'buyer@test.com'),
            ),
          ),
        ],
        child: const MaterialApp(home: WishlistPage()),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Baju Satu'), findsOneWidget);
    expect(find.text('Baju Dua'), findsOneWidget);

    final container = ProviderScope.containerOf(
      tester.element(find.byType(WishlistPage)),
    );
    await container
        .read(blockedUsersProvider.notifier)
        .blockSeller(sellerId: 'seller-1', sellerName: 'Penjual 1');
    await tester.pumpAndSettle();

    expect(find.text('Baju Satu'), findsNothing);
    expect(find.text('Baju Dua'), findsOneWidget);
  });

  testWidgets(
    'ProfilePage delete account dialog requires typing HAPUS and shows backend error honestly',
    (tester) async {
      final now = DateTime(2026, 12, 1);
      final profile = UserProfile(
        uid: 'u1',
        fullName: 'Pengguna Uji',
        email: 'u1@example.com',
        role: 'user',
        accountStatus: 'active',
        createdAt: now,
        updatedAt: now,
      );
      final stubAuth = _StubAuthRepository()
        ..deleteError = const PermissionException(
          'Masih ada pesanan aktif.',
          'active_orders_exist',
        );

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            authRepositoryProvider.overrideWithValue(stubAuth),
            authStateProvider.overrideWith(
              (ref) => Stream.value(
                const AppAuthUser(uid: 'u1', email: 'u1@example.com'),
              ),
            ),
            currentUserProfileProvider.overrideWith(
              (ref) => Stream.value(profile),
            ),
            sellerContactProvider('u1').overrideWith(
              (ref) async =>
                  SellerContact(uid: 'u1', whatsappNumber: '', updatedAt: now),
            ),
          ],
          child: const MaterialApp(home: ProfilePage()),
        ),
      );
      await tester.pumpAndSettle();

      await tester.ensureVisible(find.text('Hapus Akun'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Hapus Akun'));
      await tester.pumpAndSettle();

      expect(find.text('Hapus Akun Permanen'), findsOneWidget);
      final confirmBtn = tester.widget<ElevatedButton>(
        find.widgetWithText(ElevatedButton, 'Hapus Permanen'),
      );
      expect(confirmBtn.onPressed, isNull);

      await tester.enterText(find.byType(TextField).last, 'HAPUS');
      await tester.pump();

      await tester.tap(find.widgetWithText(ElevatedButton, 'Hapus Permanen'));
      await tester.pumpAndSettle();

      expect(stubAuth.deleteCalled, isTrue);
      expect(find.text('Masih ada pesanan aktif.'), findsOneWidget);
    },
  );
}
