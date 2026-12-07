import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:loopin/core/errors/app_exception.dart';
import 'package:loopin/core/router/route_names.dart';
import 'package:loopin/features/admin/data/admin_repository.dart';
import 'package:loopin/features/admin/models/admin_dispute.dart';
import 'package:loopin/features/admin/presentation/admin_categories_page.dart';
import 'package:loopin/features/admin/presentation/admin_dashboard_page.dart';
import 'package:loopin/features/admin/presentation/admin_products_page.dart';
import 'package:loopin/features/admin/presentation/admin_reports_page.dart';
import 'package:loopin/features/admin/presentation/admin_transactions_pages.dart';
import 'package:loopin/features/admin/presentation/admin_users_page.dart';
import 'package:loopin/features/admin/presentation/widgets/admin_shell.dart';
import 'package:loopin/features/admin/providers/admin_provider.dart';
import 'package:loopin/features/auth/models/app_auth_user.dart';
import 'package:loopin/features/auth/models/user_profile.dart';
import 'package:loopin/features/auth/providers/auth_provider.dart';
import 'package:loopin/features/catalog/data/catalog_repository.dart';
import 'package:loopin/features/catalog/models/category.dart';
import 'package:loopin/features/catalog/models/product.dart';
import 'package:loopin/features/catalog/presentation/home_page.dart';
import 'package:loopin/features/catalog/providers/catalog_provider.dart';
import 'package:loopin/features/order/models/order.dart';
import 'package:loopin/features/report/models/report.dart';
import 'package:loopin/features/wishlist/wishlist_provider.dart';
import 'package:loopin/features/wishlist/wishlist_store.dart';

UserProfile _adminProfile() {
  final now = DateTime(2026, 12, 1);
  return UserProfile(
    uid: 'admin-1',
    fullName: 'Admin Loopin',
    email: 'admin@loopin.id',
    role: 'admin',
    accountStatus: 'active',
    createdAt: now,
    updatedAt: now,
  );
}

UserProfile _customerProfile() {
  final now = DateTime(2026, 12, 1);
  return UserProfile(
    uid: 'user-1',
    fullName: 'Customer Loopin',
    email: 'customer@loopin.id',
    role: 'user',
    accountStatus: 'active',
    createdAt: now,
    updatedAt: now,
  );
}

Product _sampleProduct(String id, String title, String modStatus) {
  final now = DateTime(2026, 12, 1);
  return Product(
    id: id,
    sellerId: 'seller-1',
    sellerName: 'Toko Preloved',
    sellerCity: 'Bandung',
    title: title,
    description: 'Deskripsi $title',
    categoryId: 'top',
    categoryName: 'Atasan',
    price: 125000,
    size: 'M',
    condition: 'good',
    status: 'available',
    moderationStatus: modStatus,
    images: const [],
    searchKeywords: const ['kemeja'],
    createdAt: now,
    updatedAt: now,
  );
}

class _FakeWishlistRepository implements WishlistRepository {
  @override
  Future<List<WishlistEntry>> load(String userId) async => const [];

  @override
  Future<void> setSaved(String userId, String id, bool saved) async {}
}

class _FakeAdminRepository implements AdminRepository {
  String? deletedCategoryId;
  bool blockDeleteCategory = false;

  @override
  Future<AdminDashboardStats> getDashboardStats() async =>
      const AdminDashboardStats(
        pendingProducts: 2,
        approvedProducts: 14,
        activeUsers: 30,
        pendingReports: 1,
        totalOrders: 3,
        openDisputes: 1,
      );

  @override
  Future<List<Product>> getAllProducts({
    String? moderationStatus,
    String? categoryId,
  }) async {
    return [
      _sampleProduct('p1', 'Kemeja Flanel Uniqlo', 'pending'),
      _sampleProduct('p2', 'Jaket Denim Vintage', 'pending'),
    ];
  }

  @override
  Future<List<UserProfile>> getAllUsers() async => [
    _adminProfile(),
    _customerProfile(),
  ];

  @override
  Future<List<Category>> getAllCategories() async => [
    Category(
      id: 'top',
      name: 'Atasan',
      slug: 'atasan',
      sortOrder: 1,
      isActive: true,
      createdAt: DateTime(2026, 12, 1),
      updatedAt: DateTime(2026, 12, 1),
    ),
  ];

  @override
  Future<List<Order>> getAllOrders() async => [
    Order(
      id: 'o1',
      orderNumber: 'LPN-2026-001',
      productId: 'p1',
      buyerId: 'user-1',
      sellerId: 'seller-1',
      productTitle: 'Kemeja Flanel Uniqlo',
      productPrice: 125000,
      quantity: 1,
      subtotal: 125000,
      totalAmount: 125000,
      shippingAddress: 'Jl. Merdeka No. 1',
      paymentMethod: 'manual_qris',
      status: 'waiting_confirmation',
      createdAt: DateTime(2026, 12, 1),
      updatedAt: DateTime(2026, 12, 1),
    ),
  ];

  @override
  Future<List<Report>> getAllReports({String? status}) async => [
    Report(
      id: 'r1',
      reporterId: 'user-1',
      targetType: 'product',
      productId: 'p1',
      targetLabel: 'Kemeja Flanel Uniqlo',
      reason: 'Foto tidak sesuai',
      status: 'pending',
      createdAt: DateTime(2026, 12, 1),
      updatedAt: DateTime(2026, 12, 1),
    ),
  ];

  @override
  Future<List<AdminDispute>> getAllDisputes() async => [
    AdminDispute(
      id: 'd1',
      orderId: 'o1',
      orderNumber: 'LPN-2026-001',
      productTitle: 'Kemeja Flanel Uniqlo',
      totalAmount: 125000,
      category: 'Barang berbeda dari deskripsi',
      description: 'Warna baju berbeda dari foto.',
      status: 'open',
      createdAt: DateTime(2026, 12, 1),
    ),
    AdminDispute(
      id: 'd2',
      orderId: 'o2',
      orderNumber: 'LPN-2026-002',
      productTitle: 'Jaket Denim Vintage',
      totalAmount: 175000,
      category: 'Barang rusak',
      description: 'Resleting macet.',
      status: 'resolved_refund',
      adminDecision: 'Transaksi dibatalkan via sengketa.',
      manualRefundStatus: 'pending',
      createdAt: DateTime(2026, 12, 1),
    ),
  ];

  @override
  Future<AdminOrderEvidence> getOrderEvidenceForAdmin(String orderId) async =>
      AdminOrderEvidence(
        orderId: orderId,
        paymentStatus: 'verified',
        paymentPaidAmount: 125000,
        paymentNotes: 'Transfer via QRIS Toko',
        courier: 'JNE',
        trackingNumber: 'JNE123456',
      );

  @override
  Future<void> moderateProduct({
    required String productId,
    required String newModerationStatus,
    required String? reason,
    required String adminId,
  }) async {}

  @override
  Future<void> resolveReport({
    required String reportId,
    required String newStatus,
    required String resolutionNote,
    required String adminId,
  }) async {}

  @override
  Future<void> resolveDispute({
    required String disputeId,
    required String decision,
    required String note,
  }) async {}

  @override
  Future<void> saveCategory({
    required Category category,
    required String adminId,
  }) async {}

  @override
  Future<void> setUserStatus({
    required String userId,
    required String newStatus,
    required String? reason,
    required String adminId,
  }) async {}

  @override
  Future<void> toggleCategoryActive({
    required String categoryId,
    required bool isActive,
    required String adminId,
  }) async {}

  @override
  Future<void> deleteCategory({
    required String categoryId,
    required String adminId,
  }) async {
    if (blockDeleteCategory) {
      throw const ValidationException('Kategori masih dipakai oleh 1 produk.');
    }
    deletedCategoryId = categoryId;
  }
}

void main() {
  testWidgets(
    'AdminShell renders desktop sidebar on wide screen without overflow',
    (tester) async {
      tester.view.physicalSize = const Size(1280, 800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            currentUserProfileProvider.overrideWith(
              (ref) => Stream.value(_adminProfile()),
            ),
            adminRepositoryProvider.overrideWithValue(_FakeAdminRepository()),
          ],
          child: const MaterialApp(
            home: AdminShell(
              currentLocation: AppRoutes.adminDashboard,
              child: AdminDashboardPage(),
            ),
          ),
        ),
      );

      await tester.pumpAndSettle();

      expect(find.text('Loopin Console'), findsOneWidget);
      expect(find.text('Ringkasan Operasional'), findsOneWidget);
      expect(find.text('Kemeja Flanel Uniqlo'), findsOneWidget);
      expect(find.text('Foto tidak sesuai'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'AdminShell renders mobile navigation on narrow screen without overflow',
    (tester) async {
      tester.view.physicalSize = const Size(375, 812);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            currentUserProfileProvider.overrideWith(
              (ref) => Stream.value(_adminProfile()),
            ),
            adminRepositoryProvider.overrideWithValue(_FakeAdminRepository()),
          ],
          child: const MaterialApp(
            home: AdminShell(
              currentLocation: AppRoutes.adminDashboard,
              child: AdminDashboardPage(),
            ),
          ),
        ),
      );

      await tester.pumpAndSettle();

      expect(find.text('ADMIN'), findsOneWidget);
      expect(find.byType(NavigationBar), findsNothing);
      expect(find.byIcon(Icons.menu), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('AdminShell blocks non-admin user from viewing admin dashboard', (
    tester,
  ) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          currentUserProfileProvider.overrideWith(
            (ref) => Stream.value(_customerProfile()),
          ),
          adminRepositoryProvider.overrideWithValue(_FakeAdminRepository()),
        ],
        child: const MaterialApp(
          home: AdminShell(
            currentLocation: AppRoutes.adminDashboard,
            child: AdminDashboardPage(),
          ),
        ),
      ),
    );

    await tester.pumpAndSettle();

    expect(find.text('Akses Administrator Ditolak'), findsOneWidget);
    expect(find.text('Metrik Operasional Platform'), findsNothing);
  });

  testWidgets(
    'AdminProductsPage and AdminUsersPage search filter work on desktop DataTable',
    (tester) async {
      tester.view.physicalSize = const Size(1280, 800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            authStateProvider.overrideWith(
              (ref) => Stream.value(
                const AppAuthUser(uid: 'admin-1', email: 'admin@loopin.id'),
              ),
            ),
            currentUserProfileProvider.overrideWith(
              (ref) => Stream.value(_adminProfile()),
            ),
            adminRepositoryProvider.overrideWithValue(_FakeAdminRepository()),
          ],
          child: const MaterialApp(
            home: AdminShell(
              currentLocation: AppRoutes.adminProducts,
              child: AdminProductsPage(),
            ),
          ),
        ),
      );

      await tester.pumpAndSettle();

      expect(find.byType(DataTable), findsOneWidget);
      expect(find.text('Kemeja Flanel Uniqlo'), findsOneWidget);
      expect(find.text('Jaket Denim Vintage'), findsOneWidget);

      await tester.enterText(find.byType(TextField).first, 'Jaket');
      await tester.pump();

      expect(find.text('Kemeja Flanel Uniqlo'), findsNothing);
      expect(find.text('Jaket Denim Vintage'), findsOneWidget);

      // Verify AdminUsersPage desktop table
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            authStateProvider.overrideWith(
              (ref) => Stream.value(
                const AppAuthUser(uid: 'admin-1', email: 'admin@loopin.id'),
              ),
            ),
            currentUserProfileProvider.overrideWith(
              (ref) => Stream.value(_adminProfile()),
            ),
            adminRepositoryProvider.overrideWithValue(_FakeAdminRepository()),
          ],
          child: const MaterialApp(
            home: AdminShell(
              currentLocation: AppRoutes.adminUsers,
              child: AdminUsersPage(),
            ),
          ),
        ),
      );

      await tester.pumpAndSettle();
      expect(find.byType(DataTable), findsOneWidget);
      expect(find.text('customer@loopin.id'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('Customer HomePage does not render Admin Console shortcut', (
    tester,
  ) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          authStateProvider.overrideWith(
            (ref) => Stream.value(
              const AppAuthUser(uid: 'user-1', email: 'customer@loopin.id'),
            ),
          ),
          currentUserProfileProvider.overrideWith(
            (ref) => Stream.value(_customerProfile()),
          ),
          categoriesProvider.overrideWith((ref) async => const []),
          catalogProductsProvider.overrideWith(
            (ref) async =>
                const PaginatedProducts(products: [], hasMore: false),
          ),
          wishlistRepositoryProvider.overrideWithValue(
            _FakeWishlistRepository(),
          ),
        ],
        child: const MaterialApp(home: HomePage()),
      ),
    );

    await tester.pumpAndSettle();

    expect(find.byIcon(Icons.admin_panel_settings_outlined), findsNothing);
    expect(find.text('Panel Admin'), findsNothing);
  });

  testWidgets(
    'AdminShell displays only 6 core menu items without Log Audit or financial menus',
    (tester) async {
      tester.view.physicalSize = const Size(1280, 800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            currentUserProfileProvider.overrideWith(
              (ref) => Stream.value(_adminProfile()),
            ),
            adminRepositoryProvider.overrideWithValue(_FakeAdminRepository()),
          ],
          child: const MaterialApp(
            home: AdminShell(
              currentLocation: AppRoutes.adminDashboard,
              child: AdminDashboardPage(),
            ),
          ),
        ),
      );

      await tester.pumpAndSettle();

      expect(find.text('Ringkasan'), findsOneWidget);
      expect(find.text('Pengguna'), findsOneWidget);
      expect(find.text('Produk'), findsOneWidget);
      expect(find.text('Transaksi'), findsOneWidget);
      expect(
        find.descendant(
          of: find.byType(ListTile),
          matching: find.text('Laporan & Sengketa'),
        ),
        findsOneWidget,
      );
      expect(find.text('Kategori'), findsOneWidget);

      expect(find.text('Log Audit'), findsNothing);
      expect(find.text('Payout'), findsNothing);
      expect(find.text('Dompet'), findsNothing);
      expect(find.byType(NavigationBar), findsNothing);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'AdminCategoriesPage supports category deletion and shows validation error when in use',
    (tester) async {
      tester.view.physicalSize = const Size(1280, 800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      final fakeRepo = _FakeAdminRepository()..blockDeleteCategory = true;

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            authStateProvider.overrideWith(
              (ref) => Stream.value(
                const AppAuthUser(uid: 'admin-1', email: 'admin@loopin.id'),
              ),
            ),
            currentUserProfileProvider.overrideWith(
              (ref) => Stream.value(_adminProfile()),
            ),
            adminRepositoryProvider.overrideWithValue(fakeRepo),
          ],
          child: const MaterialApp(
            home: AdminShell(
              currentLocation: AppRoutes.adminCategories,
              child: AdminCategoriesPage(),
            ),
          ),
        ),
      );

      await tester.pumpAndSettle();

      expect(find.text('Atasan'), findsOneWidget);
      expect(find.text('Hapus'), findsOneWidget);

      await tester.tap(find.text('Hapus'));
      await tester.pumpAndSettle();
      expect(find.text('Hapus Kategori'), findsOneWidget);

      await tester.tap(find.widgetWithText(FilledButton, 'Hapus'));
      await tester.pumpAndSettle();
      expect(
        find.textContaining('Kategori masih dipakai oleh 1 produk'),
        findsOneWidget,
      );

      fakeRepo.blockDeleteCategory = false;
      await tester.tap(find.text('Hapus'));
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(FilledButton, 'Hapus'));
      await tester.pumpAndSettle();

      expect(fakeRepo.deletedCategoryId, 'top');
      expect(find.text('Kategori "Atasan" berhasil dihapus.'), findsOneWidget);
    },
  );

  testWidgets(
    'AdminOrdersPage and unified AdminReportsPage tabs render real data and proof review',
    (tester) async {
      await initializeDateFormatting('id_ID');
      tester.view.physicalSize = const Size(1280, 800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            authStateProvider.overrideWith(
              (ref) => Stream.value(
                const AppAuthUser(uid: 'admin-1', email: 'admin@loopin.id'),
              ),
            ),
            currentUserProfileProvider.overrideWith(
              (ref) => Stream.value(_adminProfile()),
            ),
            adminRepositoryProvider.overrideWithValue(_FakeAdminRepository()),
          ],
          child: const MaterialApp(
            home: AdminShell(
              currentLocation: AppRoutes.adminOrders,
              child: AdminOrdersPage(),
            ),
          ),
        ),
      );

      await tester.pumpAndSettle();
      expect(find.textContaining('LPN-2026-001'), findsOneWidget);
      expect(find.text('Menunggu Bayar'), findsOneWidget);

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            authStateProvider.overrideWith(
              (ref) => Stream.value(
                const AppAuthUser(uid: 'admin-1', email: 'admin@loopin.id'),
              ),
            ),
            currentUserProfileProvider.overrideWith(
              (ref) => Stream.value(_adminProfile()),
            ),
            adminRepositoryProvider.overrideWithValue(_FakeAdminRepository()),
          ],
          child: const MaterialApp(
            home: AdminShell(
              currentLocation: AppRoutes.adminReports,
              child: AdminReportsPage(initialTabIndex: 1),
            ),
          ),
        ),
      );

      await tester.pumpAndSettle();
      expect(find.text('Sengketa Transaksi'), findsOneWidget);
      expect(find.text('DIBATALKAN'), findsOneWidget);
      expect(
        find.text(
          'Pengembalian Dana Manual: Menunggu bukti transfer dari penjual.',
        ),
        findsOneWidget,
      );
      expect(find.text('Tinjau Bukti'), findsNWidgets(2));

      await tester.tap(find.text('Tinjau Bukti').first);
      await tester.pumpAndSettle();

      expect(find.textContaining('Bukti Pembayaran'), findsOneWidget);
      expect(find.textContaining('Bukti Pengiriman & Resi'), findsOneWidget);
      expect(find.textContaining('JNE123456'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );
}
