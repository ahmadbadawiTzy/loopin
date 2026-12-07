import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../auth/models/user_profile.dart';
import '../../catalog/models/category.dart';
import '../../catalog/models/product.dart';
import '../../order/models/order.dart';
import '../../report/models/report.dart';
import '../data/admin_repository.dart';
import '../models/admin_dispute.dart';

final adminRepositoryProvider = Provider<AdminRepository>((ref) {
  return SupabaseAdminRepository();
});

final adminDashboardStatsProvider = FutureProvider<AdminDashboardStats>((
  ref,
) async {
  final repo = ref.watch(adminRepositoryProvider);
  return repo.getDashboardStats();
});

class AdminProductFilterNotifier extends Notifier<String> {
  @override
  String build() => 'pending'; // 'pending', 'approved', 'rejected', 'suspended', 'all'

  void setFilter(String status) {
    state = status;
  }
}

final adminProductFilterProvider =
    NotifierProvider<AdminProductFilterNotifier, String>(
      AdminProductFilterNotifier.new,
    );

final adminProductsProvider = FutureProvider<List<Product>>((ref) async {
  final repo = ref.watch(adminRepositoryProvider);
  final filter = ref.watch(adminProductFilterProvider);
  return repo.getAllProducts(moderationStatus: filter == 'all' ? null : filter);
});

final adminPendingProductsProvider = FutureProvider<List<Product>>((ref) async {
  final repo = ref.watch(adminRepositoryProvider);
  return repo.getAllProducts(moderationStatus: 'pending');
});

final adminUsersProvider = FutureProvider<List<UserProfile>>((ref) async {
  final repo = ref.watch(adminRepositoryProvider);
  return repo.getAllUsers();
});

final adminCategoriesProvider = FutureProvider<List<Category>>((ref) async {
  final repo = ref.watch(adminRepositoryProvider);
  return repo.getAllCategories();
});

final adminOrdersProvider = FutureProvider<List<Order>>((ref) async {
  final repo = ref.watch(adminRepositoryProvider);
  return repo.getAllOrders();
});

final adminReportsProvider = FutureProvider<List<Report>>((ref) async {
  final repo = ref.watch(adminRepositoryProvider);
  return repo.getAllReports();
});

final adminDisputesProvider = FutureProvider<List<AdminDispute>>((ref) async {
  final repo = ref.watch(adminRepositoryProvider);
  return repo.getAllDisputes();
});

class AdminController extends AsyncNotifier<void> {
  late final AdminRepository _repo;

  @override
  FutureOr<void> build() {
    _repo = ref.watch(adminRepositoryProvider);
  }

  Future<void> moderateProduct({
    required String productId,
    required String newStatus,
    required String? reason,
    required String adminId,
  }) async {
    state = const AsyncValue.loading();
    state = await AsyncValue.guard(
      () => _repo.moderateProduct(
        productId: productId,
        newModerationStatus: newStatus,
        reason: reason,
        adminId: adminId,
      ),
    );
    ref.invalidate(adminProductsProvider);
    ref.invalidate(adminPendingProductsProvider);
    ref.invalidate(adminDashboardStatsProvider);
  }

  Future<void> setUserStatus({
    required String userId,
    required String newStatus,
    required String? reason,
    required String adminId,
  }) async {
    state = const AsyncValue.loading();
    state = await AsyncValue.guard(
      () => _repo.setUserStatus(
        userId: userId,
        newStatus: newStatus,
        reason: reason,
        adminId: adminId,
      ),
    );
    ref.invalidate(adminUsersProvider);
    ref.invalidate(adminDashboardStatsProvider);
  }

  Future<void> saveCategory({
    required Category category,
    required String adminId,
  }) async {
    state = const AsyncValue.loading();
    state = await AsyncValue.guard(
      () => _repo.saveCategory(category: category, adminId: adminId),
    );
    ref.invalidate(adminCategoriesProvider);
  }

  Future<void> toggleCategoryActive({
    required String categoryId,
    required bool isActive,
    required String adminId,
  }) async {
    state = const AsyncValue.loading();
    state = await AsyncValue.guard(
      () => _repo.toggleCategoryActive(
        categoryId: categoryId,
        isActive: isActive,
        adminId: adminId,
      ),
    );
    ref.invalidate(adminCategoriesProvider);
  }

  Future<void> deleteCategory({
    required String categoryId,
    required String adminId,
  }) async {
    state = const AsyncValue.loading();
    state = await AsyncValue.guard(
      () => _repo.deleteCategory(categoryId: categoryId, adminId: adminId),
    );
    ref.invalidate(adminCategoriesProvider);
  }

  Future<void> resolveReport({
    required String reportId,
    required String newStatus,
    required String resolutionNote,
    required String adminId,
  }) async {
    state = const AsyncValue.loading();
    state = await AsyncValue.guard(
      () => _repo.resolveReport(
        reportId: reportId,
        newStatus: newStatus,
        resolutionNote: resolutionNote,
        adminId: adminId,
      ),
    );
    ref.invalidate(adminReportsProvider);
    ref.invalidate(adminDashboardStatsProvider);
  }

  Future<void> resolveDispute({
    required String disputeId,
    required String decision,
    required String note,
  }) async {
    state = const AsyncValue.loading();
    state = await AsyncValue.guard(
      () => _repo.resolveDispute(
        disputeId: disputeId,
        decision: decision,
        note: note,
      ),
    );
    ref.invalidate(adminDisputesProvider);
    ref.invalidate(adminOrdersProvider);
    ref.invalidate(adminDashboardStatsProvider);
  }
}

final adminControllerProvider = AsyncNotifierProvider<AdminController, void>(
  AdminController.new,
);
