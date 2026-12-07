import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/config/supabase_config.dart';
import '../../../core/constants/app_constants.dart';
import '../../../core/errors/app_exception.dart';
import '../../../core/logging/app_logger.dart';
import '../../auth/models/user_profile.dart';
import '../../catalog/models/category.dart';
import '../../catalog/models/product.dart';
import '../../order/models/order.dart';
import '../../report/models/report.dart';
import '../models/admin_dispute.dart';

class AdminDashboardStats {
  final int pendingProducts;
  final int approvedProducts;
  final int activeUsers;
  final int pendingReports;
  final int totalOrders;
  final int openDisputes;

  const AdminDashboardStats({
    required this.pendingProducts,
    required this.approvedProducts,
    required this.activeUsers,
    required this.pendingReports,
    this.totalOrders = 0,
    this.openDisputes = 0,
  });
}

abstract class AdminRepository {
  Future<AdminDashboardStats> getDashboardStats();
  Future<List<Product>> getAllProducts({
    String? moderationStatus,
    String? categoryId,
  });
  Future<void> moderateProduct({
    required String productId,
    required String newModerationStatus,
    required String? reason,
    required String adminId,
  });
  Future<List<UserProfile>> getAllUsers();
  Future<void> setUserStatus({
    required String userId,
    required String newStatus,
    required String? reason,
    required String adminId,
  });
  Future<List<Category>> getAllCategories();
  Future<void> saveCategory({
    required Category category,
    required String adminId,
  });
  Future<void> toggleCategoryActive({
    required String categoryId,
    required bool isActive,
    required String adminId,
  });
  Future<void> deleteCategory({
    required String categoryId,
    required String adminId,
  });
  Future<List<Order>> getAllOrders();
  Future<List<Report>> getAllReports({String? status});
  Future<void> resolveReport({
    required String reportId,
    required String newStatus,
    required String resolutionNote,
    required String adminId,
  });
  Future<List<AdminDispute>> getAllDisputes();
  Future<AdminOrderEvidence> getOrderEvidenceForAdmin(String orderId);
  Future<void> resolveDispute({
    required String disputeId,
    required String decision,
    required String note,
  });
}

class SupabaseAdminRepository implements AdminRepository {
  final SupabaseClient _supabase;
  SupabaseAdminRepository({SupabaseClient? supabase})
    : _supabase = supabase ?? SupabaseConfig.client;

  Future<void> _applyAction(
    String action,
    String targetId, [
    Map<String, Object?> values = const {},
  ]) async {
    try {
      await _supabase.rpc<void>(
        'loopin_admin_action',
        params: {
          'p_action': action,
          'p_target_id': targetId,
          'p_values': values,
        },
      );
    } on PostgrestException catch (error) {
      if (error.code == '42501') throw PermissionException(error.message);
      if (error.code == '23503') throw ValidationException(error.message);
      throw ServerException(error.message);
    }
  }

  @override
  Future<AdminDashboardStats> getDashboardStats() async {
    try {
      final pendingProductsRes = await _supabase
          .from('products')
          .count(CountOption.exact)
          .eq('moderation_status', AppConstants.modPending);

      final approvedProductsRes = await _supabase
          .from('products')
          .count(CountOption.exact)
          .eq('moderation_status', AppConstants.modApproved);

      final activeUsersRes = await _supabase
          .from('profiles')
          .count(CountOption.exact)
          .eq('account_status', AppConstants.accountActive);

      final pendingReportsRes = await _supabase
          .from('reports')
          .count(CountOption.exact)
          .eq('status', 'pending');

      final totalOrdersRes = await _supabase
          .from('orders')
          .count(CountOption.exact);

      final openDisputesRes = await _supabase
          .from('order_disputes')
          .count(CountOption.exact)
          .inFilter('status', ['open', 'under_review']);

      return AdminDashboardStats(
        pendingProducts: pendingProductsRes,
        approvedProducts: approvedProductsRes,
        activeUsers: activeUsersRes,
        pendingReports: pendingReportsRes,
        totalOrders: totalOrdersRes,
        openDisputes: openDisputesRes,
      );
    } catch (e, st) {
      AppLogger.error('Error fetching admin stats in Supabase', e, st);
      throw const ServerException('Gagal memuat statistik dashboard.');
    }
  }

  @override
  Future<List<Product>> getAllProducts({
    String? moderationStatus,
    String? categoryId,
  }) async {
    try {
      var query = _supabase
          .from('products')
          .select(
            '*, profiles(full_name, city), categories(name), product_images(*)',
          );

      if (moderationStatus != null && moderationStatus != 'all') {
        query = query.eq('moderation_status', moderationStatus);
      }

      if (categoryId != null && categoryId != 'all') {
        query = query.eq('category_id', categoryId);
      }

      final response = await query.order('created_at', ascending: false);
      final list = (response as List).cast<Map<String, dynamic>>();
      return list
          .map((doc) => Product.fromMap(doc['id'] as String, doc))
          .toList();
    } catch (e, st) {
      AppLogger.error('Error in getAllProducts Supabase', e, st);
      throw const ServerException('Gagal memuat produk untuk moderasi.');
    }
  }

  @override
  Future<void> moderateProduct({
    required String productId,
    required String newModerationStatus,
    required String? reason,
    required String adminId,
  }) async {
    try {
      await _applyAction('moderate_product', productId, {
        'status': newModerationStatus,
        'reason': reason,
      });
    } on AppException {
      rethrow;
    } catch (e, st) {
      AppLogger.error('Error moderating product in Supabase', e, st);
      throw const PermissionException('Gagal memoderasi produk.');
    }
  }

  @override
  Future<List<UserProfile>> getAllUsers() async {
    try {
      final response = await _supabase
          .from('profiles')
          .select()
          .order('created_at', ascending: false);

      final list = (response as List).cast<Map<String, dynamic>>();
      return list
          .map((doc) => UserProfile.fromMap(doc['id'] as String, doc))
          .toList();
    } catch (e, st) {
      AppLogger.error('Error fetching users in Supabase', e, st);
      throw const ServerException('Gagal memuat daftar pengguna.');
    }
  }

  @override
  Future<void> setUserStatus({
    required String userId,
    required String newStatus,
    required String? reason,
    required String adminId,
  }) async {
    try {
      await _applyAction('set_user_status', userId, {
        'status': newStatus,
        'reason': reason,
      });
    } on AppException {
      rethrow;
    } catch (e, st) {
      AppLogger.error('Error updating user status in Supabase', e, st);
      throw const PermissionException('Gagal mengubah status akun pengguna.');
    }
  }

  @override
  Future<List<Category>> getAllCategories() async {
    try {
      final response = await _supabase
          .from('categories')
          .select()
          .order('sort_order', ascending: true);

      final list = (response as List).cast<Map<String, dynamic>>();
      return list
          .map((doc) => Category.fromMap(doc['id'] as String, doc))
          .toList();
    } catch (e, st) {
      AppLogger.error('Error fetching categories in Supabase', e, st);
      throw const ServerException('Gagal memuat data kategori.');
    }
  }

  @override
  Future<void> saveCategory({
    required Category category,
    required String adminId,
  }) async {
    try {
      await _applyAction('save_category', category.id, {
        'name': category.name,
        'slug': category.slug,
        'sort_order': category.sortOrder,
        'is_active': category.isActive,
      });
    } on AppException {
      rethrow;
    } catch (e, st) {
      AppLogger.error('Error saving category in Supabase', e, st);
      throw const PermissionException('Gagal menyimpan kategori.');
    }
  }

  @override
  Future<void> toggleCategoryActive({
    required String categoryId,
    required bool isActive,
    required String adminId,
  }) async {
    try {
      await _applyAction('toggle_category', categoryId, {
        'is_active': isActive,
      });
    } on AppException {
      rethrow;
    } catch (e, st) {
      AppLogger.error('Error toggling category in Supabase', e, st);
      throw const PermissionException('Gagal memperbarui status kategori.');
    }
  }

  @override
  Future<void> deleteCategory({
    required String categoryId,
    required String adminId,
  }) async {
    try {
      await _applyAction('delete_category', categoryId);
    } on AppException {
      rethrow;
    } catch (e, st) {
      AppLogger.error('Error deleting category in Supabase', e, st);
      throw const PermissionException('Gagal menghapus kategori.');
    }
  }

  @override
  Future<List<Order>> getAllOrders() async {
    try {
      final rows = await _supabase
          .from('orders')
          .select()
          .order('created_at', ascending: false)
          .limit(100);
      return (rows as List)
          .map(
            (m) => Order.fromMap(
              m['id'] as String,
              Map<String, dynamic>.from(m as Map),
            ),
          )
          .toList();
    } catch (e, st) {
      AppLogger.error(
        'Error fetching orders in SupabaseAdminRepository',
        e,
        st,
      );
      throw const ServerException('Gagal memuat daftar transaksi.');
    }
  }

  @override
  Future<List<Report>> getAllReports({String? status}) async {
    try {
      var query = _supabase.from('reports').select();
      if (status != null && status != 'all') {
        query = query.eq('status', status);
      }

      final response = await query.order('created_at', ascending: false);
      final list = (response as List).cast<Map<String, dynamic>>();
      return list
          .map((doc) => Report.fromMap(doc['id'] as String, doc))
          .toList();
    } catch (e, st) {
      AppLogger.error('Error fetching reports in Supabase', e, st);
      throw const ServerException('Gagal memuat laporan pengaduan.');
    }
  }

  @override
  Future<void> resolveReport({
    required String reportId,
    required String newStatus,
    required String resolutionNote,
    required String adminId,
  }) async {
    try {
      await _applyAction('resolve_report', reportId, {
        'status': newStatus,
        'note': resolutionNote,
      });
    } on AppException {
      rethrow;
    } catch (e, st) {
      AppLogger.error('Error resolving report in Supabase', e, st);
      throw const PermissionException('Gagal memproses laporan.');
    }
  }

  @override
  Future<List<AdminDispute>> getAllDisputes() async {
    try {
      final rows = await _supabase
          .from('order_disputes')
          .select('*, orders(order_number, product_title, total_amount)')
          .order('created_at', ascending: false);
      return (rows as List)
          .map((m) => AdminDispute.fromMap(Map<String, dynamic>.from(m as Map)))
          .toList();
    } catch (e, st) {
      AppLogger.error(
        'Error fetching disputes in SupabaseAdminRepository',
        e,
        st,
      );
      throw const ServerException('Gagal memuat daftar sengketa.');
    }
  }

  Future<String?> _signedUrlOrNull(String bucket, String path) async {
    if (path.isEmpty) return null;
    try {
      return await _supabase.storage.from(bucket).createSignedUrl(path, 3600);
    } catch (e, st) {
      AppLogger.warning('Failed to create signed URL for $bucket/$path', e, st);
      return null;
    }
  }

  @override
  Future<AdminOrderEvidence> getOrderEvidenceForAdmin(String orderId) async {
    try {
      final proofRows = await _supabase
          .from('payment_proofs')
          .select()
          .eq('order_id', orderId)
          .order('created_at', ascending: false)
          .limit(1);

      String? paymentStatus;
      String? paymentProofUrl;
      int? paymentPaidAmount;
      String? paymentNotes;

      final proofList = (proofRows as List);
      if (proofList.isNotEmpty) {
        final proof = Map<String, dynamic>.from(proofList.first as Map);
        paymentStatus = proof['status'] as String?;
        paymentPaidAmount = (proof['paid_amount'] as num?)?.toInt();
        paymentNotes = proof['notes'] as String?;
        final path = (proof['proof_image_path'] as String?) ?? '';
        paymentProofUrl = await _signedUrlOrNull('payment-proofs', path);
      }

      final shipmentRow = await _supabase
          .from('shipments')
          .select('courier, tracking_number, shipment_evidence(*)')
          .eq('order_id', orderId)
          .maybeSingle();

      String? courier;
      String? trackingNumber;
      final shipmentEvidence = <AdminShipmentEvidenceItem>[];
      if (shipmentRow != null) {
        courier = shipmentRow['courier'] as String?;
        trackingNumber = shipmentRow['tracking_number'] as String?;
        final rawItems =
            (shipmentRow['shipment_evidence'] as List<dynamic>? ?? const []);
        for (final item in rawItems) {
          final map = Map<String, dynamic>.from(item as Map);
          final path = (map['storage_path'] as String?) ?? '';
          final signed = await _signedUrlOrNull('evidence', path);
          if (signed != null) {
            shipmentEvidence.add(
              AdminShipmentEvidenceItem(
                stage:
                    (map['evidence_type'] as String?) ??
                    (map['stage'] as String?) ??
                    'bukti',
                url: signed,
              ),
            );
          }
        }
      }

      final disputeRow = await _supabase
          .from('order_disputes')
          .select(
            'evidence_paths, manual_refund_status, manual_refund_proof_path, manual_refund_note',
          )
          .eq('order_id', orderId)
          .maybeSingle();
      final disputeUrls = <String>[];
      var manualRefundStatus = 'none';
      String? manualRefundProofUrl;
      String? manualRefundNote;
      if (disputeRow != null) {
        manualRefundStatus =
            (disputeRow['manual_refund_status'] as String?) ?? 'none';
        manualRefundNote = disputeRow['manual_refund_note'] as String?;
        final refundProofPath =
            (disputeRow['manual_refund_proof_path'] as String?) ?? '';
        if (refundProofPath.isNotEmpty) {
          manualRefundProofUrl = await _signedUrlOrNull(
            'evidence',
            refundProofPath,
          );
        }
        final paths =
            (disputeRow['evidence_paths'] as List<dynamic>? ?? const [])
                .map((e) => e.toString())
                .where((e) => e.isNotEmpty);
        for (final p in paths) {
          final signed = await _signedUrlOrNull('evidence', p);
          if (signed != null) disputeUrls.add(signed);
        }
      }

      return AdminOrderEvidence(
        orderId: orderId,
        paymentStatus: paymentStatus,
        paymentProofUrl: paymentProofUrl,
        paymentPaidAmount: paymentPaidAmount,
        paymentNotes: paymentNotes,
        courier: courier,
        trackingNumber: trackingNumber,
        shipmentEvidence: shipmentEvidence,
        disputeEvidenceUrls: disputeUrls,
        manualRefundStatus: manualRefundStatus,
        manualRefundProofUrl: manualRefundProofUrl,
        manualRefundNote: manualRefundNote,
      );
    } catch (e, st) {
      AppLogger.error('Error loading admin order evidence', e, st);
      throw const ServerException('Gagal memuat bukti transaksi.');
    }
  }

  @override
  Future<void> resolveDispute({
    required String disputeId,
    required String decision,
    required String note,
  }) async {
    try {
      await _supabase.rpc<dynamic>(
        'admin_resolve_dispute',
        params: {
          'p_dispute_id': disputeId,
          'p_decision': decision,
          'p_note': note,
        },
      );
    } on PostgrestException catch (e) {
      throw ServerException(e.message);
    } catch (e, st) {
      AppLogger.error(
        'Error resolving dispute in SupabaseAdminRepository',
        e,
        st,
      );
      throw const PermissionException('Gagal menyelesaikan sengketa.');
    }
  }
}
