import 'dart:io';

import 'package:supabase_flutter/supabase_flutter.dart'
    hide AuthException, StorageException;
import 'package:uuid/uuid.dart';

import '../../../core/config/supabase_config.dart';
import '../../../core/errors/app_exception.dart';
import '../../../core/logging/app_logger.dart';
import '../models/order.dart';
import '../models/payment_proof.dart';

class CheckoutResult {
  final String checkoutGroupId;
  final String externalReference;
  final List<String> paymentReferences;
  final int amount;
  final DateTime expiresAt;

  const CheckoutResult({
    required this.checkoutGroupId,
    required this.externalReference,
    this.paymentReferences = const [],
    required this.amount,
    required this.expiresAt,
  });
}

class OrderTimelineEvent {
  final String id;
  final String actorRole;
  final String eventType;
  final String title;
  final String? description;
  final DateTime createdAt;

  const OrderTimelineEvent({
    required this.id,
    required this.actorRole,
    required this.eventType,
    required this.title,
    this.description,
    required this.createdAt,
  });
}

class OrderShipmentEvidenceItem {
  final String evidenceType;
  final String storagePath;
  final String? signedUrl;

  const OrderShipmentEvidenceItem({
    required this.evidenceType,
    required this.storagePath,
    this.signedUrl,
  });
}

class OrderShipmentInfo {
  final String id;
  final String courier;
  final String? trackingNumber;
  final String status;
  final DateTime? handoverAt;
  final DateTime? deliveredAt;
  final List<Map<String, dynamic>> trackingHistory;
  final List<OrderShipmentEvidenceItem> evidenceItems;

  const OrderShipmentInfo({
    required this.id,
    required this.courier,
    this.trackingNumber,
    required this.status,
    this.handoverAt,
    this.deliveredAt,
    this.trackingHistory = const [],
    this.evidenceItems = const [],
  });
}

class OrderDisputeInfo {
  final String id;
  final String orderId;
  final String category;
  final String description;
  final String status;
  final String? adminDecision;
  final List<String> evidenceSignedUrls;
  final String manualRefundStatus;
  final String? manualRefundProofSignedUrl;
  final String? manualRefundNote;
  final DateTime? manualRefundConfirmedAt;
  final DateTime createdAt;

  const OrderDisputeInfo({
    required this.id,
    required this.orderId,
    required this.category,
    required this.description,
    required this.status,
    this.adminDecision,
    this.evidenceSignedUrls = const [],
    this.manualRefundStatus = 'none',
    this.manualRefundProofSignedUrl,
    this.manualRefundNote,
    this.manualRefundConfirmedAt,
    required this.createdAt,
  });

  bool get isCancelledDecision =>
      status == 'resolved_refund' || status == 'resolved_cancelled';
  bool get needsManualRefund =>
      isCancelledDecision && manualRefundStatus == 'pending';
  bool get isManualRefundConfirmed => manualRefundStatus == 'confirmed';
}

abstract class OrderRepository {
  Future<List<Order>> getMyBuyerOrders();
  Future<List<Order>> getMySellerOrders();
  Future<Order?> getOrderDetail(String orderId);

  Future<CheckoutResult> checkoutItems({
    required List<String> productIds,
    required String recipientName,
    required String recipientPhone,
    required String shippingAddress,
    required String courier,
    required String paymentMethod,
    String? notes,
    required String idempotencyKey,
  });

  Future<Map<String, dynamic>?> getPaymentByReference(String externalRef);
  Future<Map<String, dynamic>?> getPaymentByOrderId(String orderId);
  Future<List<Map<String, dynamic>>> getCheckoutGroupPayments(
    String checkoutGroupId,
  );
  Future<void> selectPaymentMethod({
    required String orderId,
    required String paymentMethodId,
  });
  Future<String> uploadPaymentProofFile({
    required String orderId,
    required File file,
  });
  Future<String> submitPaymentProof({
    required String orderId,
    String? paymentMethodId,
    required String proofImagePath,
    required int paidAmount,
    required DateTime paidAt,
    String? notes,
  });
  Future<List<PaymentProof>> getPaymentProofs(String orderId);
  Future<String?> getPaymentProofSignedUrl(String path);
  Future<void> sellerVerifyPayment({
    required String orderId,
    required bool approved,
    String? reason,
  });
  Future<void> cancelPendingOrder(String orderId, {String? reason});
  Future<List<Order>> getSellerPendingPaymentVerifications();
  Future<List<OrderTimelineEvent>> getOrderTimeline(String orderId);
  Future<OrderShipmentInfo?> getOrderShipment(String orderId);
  Future<OrderDisputeInfo?> getOrderDispute(String orderId);
  Future<String> uploadEvidenceFile({
    required String orderId,
    required File file,
    required String prefix,
  });
  Future<void> sellerSubmitShipment({
    required String orderId,
    required String courier,
    required String trackingNumber,
    required String prePackPath,
    required String packedPath,
    required String labelPath,
  });
  Future<void> buyerConfirmDelivery(String orderId, {String? notes});
  Future<void> buyerOpenDispute({
    required String orderId,
    required String category,
    required String description,
    required List<String> evidencePaths,
  });
  Future<void> recordManualRefundConfirmation({
    required String disputeId,
    required String proofPath,
    String? note,
  });
}

class SupabaseOrderRepository implements OrderRepository {
  final SupabaseClient _supabase;
  final Uuid _uuid;

  SupabaseOrderRepository({SupabaseClient? supabase, Uuid? uuid})
    : _supabase = supabase ?? SupabaseConfig.client,
      _uuid = uuid ?? const Uuid();

  @override
  Future<List<Order>> getMyBuyerOrders() async {
    final currentUid = _supabase.auth.currentUser?.id;
    if (currentUid == null) return const [];

    try {
      final response = await _supabase
          .from('orders')
          .select()
          .eq('buyer_id', currentUid)
          .order('created_at', ascending: false);

      final list = (response as List).cast<Map<String, dynamic>>();
      return list
          .map((doc) => Order.fromMap(doc['id'] as String, doc))
          .toList();
    } catch (e, st) {
      AppLogger.error('Error fetching buyer orders in Supabase', e, st);
      throw const ServerException('Gagal memuat riwayat pesanan Anda.');
    }
  }

  @override
  Future<List<Order>> getMySellerOrders() async {
    final currentUid = _supabase.auth.currentUser?.id;
    if (currentUid == null) return const [];

    try {
      final response = await _supabase
          .from('orders')
          .select()
          .eq('seller_id', currentUid)
          .order('created_at', ascending: false);

      final list = (response as List).cast<Map<String, dynamic>>();
      return list
          .map((doc) => Order.fromMap(doc['id'] as String, doc))
          .toList();
    } catch (e, st) {
      AppLogger.error('Error fetching seller orders in Supabase', e, st);
      throw const ServerException('Gagal memuat pesanan masuk.');
    }
  }

  @override
  Future<Order?> getOrderDetail(String orderId) async {
    try {
      final response = await _supabase
          .from('orders')
          .select()
          .eq('id', orderId)
          .maybeSingle();

      if (response == null) return null;
      return Order.fromMap(orderId, Map<String, dynamic>.from(response));
    } catch (e, st) {
      AppLogger.error('Error fetching order detail in Supabase', e, st);
      throw const ServerException('Gagal memuat detail pesanan.');
    }
  }

  @override
  Future<CheckoutResult> checkoutItems({
    required List<String> productIds,
    required String recipientName,
    required String recipientPhone,
    required String shippingAddress,
    required String courier,
    required String paymentMethod,
    String? notes,
    required String idempotencyKey,
  }) async {
    try {
      final res = await _supabase.rpc<dynamic>(
        'checkout_cart_or_items',
        params: {
          'p_product_ids': productIds,
          'p_recipient_name': recipientName.trim(),
          'p_recipient_phone': recipientPhone.trim(),
          'p_shipping_address': shippingAddress.trim(),
          'p_courier': courier,
          'p_payment_method': paymentMethod,
          'p_notes': notes?.trim(),
          'p_idempotency_key': idempotencyKey,
        },
      );
      final data = Map<String, dynamic>.from(res as Map);

      final rawRefs = data['payment_references'] as List<dynamic>? ?? const [];
      return CheckoutResult(
        checkoutGroupId: data['checkout_group_id'] as String,
        externalReference: (data['external_reference'] as String?) ?? '',
        paymentReferences: rawRefs.map((e) => e.toString()).toList(),
        amount: ((data['total_amount'] ?? data['amount'] ?? 0) as num).toInt(),
        expiresAt:
            DateTime.tryParse(data['expires_at'] as String? ?? '') ??
            DateTime.now().add(const Duration(hours: 24)),
      );
    } on PostgrestException catch (e) {
      throw ServerException(e.message);
    } catch (e) {
      throw ServerException('Gagal memproses checkout: $e');
    }
  }

  @override
  Future<Map<String, dynamic>?> getPaymentByReference(
    String externalRef,
  ) async {
    final row = await _supabase
        .from('payments')
        .select('*, orders(*)')
        .eq('external_reference', externalRef)
        .maybeSingle();
    return row == null ? null : Map<String, dynamic>.from(row);
  }

  @override
  Future<Map<String, dynamic>?> getPaymentByOrderId(String orderId) async {
    final row = await _supabase
        .from('payments')
        .select()
        .eq('order_id', orderId)
        .order('created_at', ascending: false)
        .limit(1)
        .maybeSingle();
    return row == null ? null : Map<String, dynamic>.from(row);
  }

  @override
  Future<List<Map<String, dynamic>>> getCheckoutGroupPayments(
    String checkoutGroupId,
  ) async {
    final rows = await _supabase
        .from('payments')
        .select('*, orders(*)')
        .eq('checkout_group_id', checkoutGroupId)
        .order('created_at', ascending: true);
    return (rows as List)
        .map((e) => Map<String, dynamic>.from(e as Map))
        .toList();
  }

  @override
  Future<void> selectPaymentMethod({
    required String orderId,
    required String paymentMethodId,
  }) async {
    try {
      await _supabase.rpc<dynamic>(
        'buyer_select_payment_method',
        params: {'p_order_id': orderId, 'p_payment_method_id': paymentMethodId},
      );
    } on PostgrestException catch (e) {
      throw ServerException(e.message);
    }
  }

  @override
  Future<String> uploadPaymentProofFile({
    required String orderId,
    required File file,
  }) async {
    final uid = _supabase.auth.currentUser?.id;
    if (uid == null) throw const AuthException('Belum terautentikasi.');
    if (!await file.exists()) {
      throw const StorageException('File bukti pembayaran tidak ditemukan.');
    }
    final bytes = await file.readAsBytes();
    if (bytes.isEmpty || bytes.length > 5 * 1024 * 1024) {
      throw const StorageException(
        'Ukuran file bukti pembayaran maksimal 5 MB.',
      );
    }
    final lower = file.path.toLowerCase();
    final ext = lower.endsWith('.png')
        ? 'png'
        : lower.endsWith('.webp')
        ? 'webp'
        : 'jpg';
    final contentType = ext == 'png'
        ? 'image/png'
        : ext == 'webp'
        ? 'image/webp'
        : 'image/jpeg';
    final path = '$uid/$orderId/${_uuid.v4()}.$ext';
    await _supabase.storage
        .from('payment-proofs')
        .uploadBinary(
          path,
          bytes,
          fileOptions: FileOptions(contentType: contentType, upsert: false),
        );
    return path;
  }

  @override
  Future<String> submitPaymentProof({
    required String orderId,
    String? paymentMethodId,
    required String proofImagePath,
    required int paidAmount,
    required DateTime paidAt,
    String? notes,
  }) async {
    try {
      final res = await _supabase.rpc<dynamic>(
        'buyer_submit_payment_proof',
        params: {
          'p_order_id': orderId,
          'p_payment_method_id': paymentMethodId,
          'p_proof_image_path': proofImagePath,
          'p_paid_amount': paidAmount,
          'p_paid_at': paidAt.toIso8601String(),
          'p_notes': notes?.trim().isEmpty == true ? null : notes?.trim(),
        },
      );
      return res.toString();
    } on PostgrestException catch (e) {
      throw ServerException(e.message);
    }
  }

  @override
  Future<List<PaymentProof>> getPaymentProofs(String orderId) async {
    final rows = await _supabase
        .from('payment_proofs')
        .select()
        .eq('order_id', orderId)
        .order('created_at', ascending: false);
    return (rows as List)
        .map((m) => PaymentProof.fromMap(Map<String, dynamic>.from(m as Map)))
        .toList();
  }

  @override
  Future<String?> getPaymentProofSignedUrl(String path) async {
    if (path.isEmpty) return null;
    try {
      return await _supabase.storage
          .from('payment-proofs')
          .createSignedUrl(path, 3600);
    } catch (_) {
      return null;
    }
  }

  @override
  Future<void> sellerVerifyPayment({
    required String orderId,
    required bool approved,
    String? reason,
  }) async {
    try {
      await _supabase.rpc<dynamic>(
        'seller_verify_payment',
        params: {
          'p_order_id': orderId,
          'p_approved': approved,
          'p_reason': reason?.trim().isEmpty == true ? null : reason?.trim(),
        },
      );
    } on PostgrestException catch (e) {
      throw ServerException(e.message);
    }
  }

  @override
  Future<void> cancelPendingOrder(String orderId, {String? reason}) async {
    try {
      await _supabase.rpc<dynamic>(
        'buyer_cancel_pending_order',
        params: {'p_order_id': orderId, 'p_reason': reason},
      );
    } on PostgrestException catch (e) {
      throw ServerException(e.message);
    }
  }

  @override
  Future<List<Order>> getSellerPendingPaymentVerifications() async {
    final uid = _supabase.auth.currentUser?.id;
    if (uid == null) return const [];
    final rows = await _supabase
        .from('orders')
        .select()
        .eq('seller_id', uid)
        .inFilter('status', ['waiting_confirmation', 'payment_verification'])
        .order('updated_at', ascending: false);
    return (rows as List).map((m) {
      final map = Map<String, dynamic>.from(m as Map);
      return Order.fromMap(map['id'] as String, map);
    }).toList();
  }

  @override
  Future<List<OrderTimelineEvent>> getOrderTimeline(String orderId) async {
    final rows = await _supabase
        .from('order_timeline')
        .select()
        .eq('order_id', orderId)
        .order('created_at', ascending: true);

    return (rows as List).map((m) {
      final map = Map<String, dynamic>.from(m as Map);
      return OrderTimelineEvent(
        id: map['id'] as String,
        actorRole: map['actor_role'] as String,
        eventType: map['event_type'] as String,
        title: map['title'] as String,
        description: map['description'] as String?,
        createdAt:
            DateTime.tryParse(map['created_at'] as String? ?? '') ??
            DateTime.now(),
      );
    }).toList();
  }

  Future<String?> _createEvidenceSignedUrl(String path) async {
    try {
      return await _supabase.storage
          .from('evidence')
          .createSignedUrl(path, 3600);
    } catch (_) {
      return null;
    }
  }

  @override
  Future<OrderShipmentInfo?> getOrderShipment(String orderId) async {
    final row = await _supabase
        .from('shipments')
        .select('*, shipment_evidence(*)')
        .eq('order_id', orderId)
        .maybeSingle();
    if (row == null) return null;

    final rawEvidences = (row['shipment_evidence'] as List<dynamic>? ?? []);
    final evidenceItems = <OrderShipmentEvidenceItem>[];
    for (final ev in rawEvidences) {
      final evMap = Map<String, dynamic>.from(ev as Map);
      final path = evMap['storage_path'] as String;
      final signed = await _createEvidenceSignedUrl(path);
      evidenceItems.add(
        OrderShipmentEvidenceItem(
          evidenceType: evMap['evidence_type'] as String,
          storagePath: path,
          signedUrl: signed,
        ),
      );
    }

    final rawHistory = (row['tracking_history'] as List<dynamic>? ?? [])
        .map((e) => Map<String, dynamic>.from(e as Map))
        .toList();

    return OrderShipmentInfo(
      id: row['id'] as String,
      courier: row['courier'] as String,
      trackingNumber: row['tracking_number'] as String?,
      status: row['status'] as String,
      handoverAt: DateTime.tryParse(row['handover_at'] as String? ?? ''),
      deliveredAt: DateTime.tryParse(row['delivered_at'] as String? ?? ''),
      trackingHistory: rawHistory,
      evidenceItems: evidenceItems,
    );
  }

  @override
  Future<OrderDisputeInfo?> getOrderDispute(String orderId) async {
    final row = await _supabase
        .from('order_disputes')
        .select()
        .eq('order_id', orderId)
        .maybeSingle();
    if (row == null) return null;

    final rawPaths = (row['evidence_paths'] as List<dynamic>? ?? [])
        .cast<String>();
    final signedUrls = <String>[];
    for (final p in rawPaths) {
      final url = await _createEvidenceSignedUrl(p);
      if (url != null) signedUrls.add(url);
    }

    final refundProofPath = (row['manual_refund_proof_path'] as String?) ?? '';
    final refundProofSignedUrl = refundProofPath.isNotEmpty
        ? await _createEvidenceSignedUrl(refundProofPath)
        : null;

    return OrderDisputeInfo(
      id: row['id'] as String,
      orderId: row['order_id'] as String,
      category: row['category'] as String,
      description: row['description'] as String,
      status: row['status'] as String,
      adminDecision: row['admin_decision'] as String?,
      evidenceSignedUrls: signedUrls,
      manualRefundStatus: (row['manual_refund_status'] as String?) ?? 'none',
      manualRefundProofSignedUrl: refundProofSignedUrl,
      manualRefundNote: row['manual_refund_note'] as String?,
      manualRefundConfirmedAt: row['manual_refund_confirmed_at'] != null
          ? DateTime.tryParse(row['manual_refund_confirmed_at'] as String)
          : null,
      createdAt:
          DateTime.tryParse(row['created_at'] as String? ?? '') ??
          DateTime.now(),
    );
  }

  @override
  Future<String> uploadEvidenceFile({
    required String orderId,
    required File file,
    required String prefix,
  }) async {
    final uid = _supabase.auth.currentUser?.id;
    if (uid == null) throw const AuthException('Belum terautentikasi.');
    if (!await file.exists()) {
      throw const StorageException('File foto bukti tidak ditemukan.');
    }
    final bytes = await file.readAsBytes();
    if (bytes.isEmpty || bytes.length > 5 * 1024 * 1024) {
      throw const StorageException('Ukuran file foto bukti maksimal 5 MB.');
    }
    final lower = file.path.toLowerCase();
    final ext = lower.endsWith('.png')
        ? 'png'
        : lower.endsWith('.webp')
        ? 'webp'
        : 'jpg';
    final contentType = ext == 'png'
        ? 'image/png'
        : ext == 'webp'
        ? 'image/webp'
        : 'image/jpeg';
    final path = '$uid/$orderId/${prefix}_${_uuid.v4()}.$ext';
    await _supabase.storage
        .from('evidence')
        .uploadBinary(
          path,
          bytes,
          fileOptions: FileOptions(contentType: contentType, upsert: false),
        );
    return path;
  }

  @override
  Future<void> sellerSubmitShipment({
    required String orderId,
    required String courier,
    required String trackingNumber,
    required String prePackPath,
    required String packedPath,
    required String labelPath,
  }) async {
    try {
      await _supabase.rpc<dynamic>(
        'seller_submit_shipment',
        params: {
          'p_order_id': orderId,
          'p_courier': courier,
          'p_tracking_number': trackingNumber,
          'p_pre_pack_path': prePackPath,
          'p_packed_path': packedPath,
          'p_label_path': labelPath,
        },
      );
    } on PostgrestException catch (e) {
      throw ServerException(e.message);
    }
  }

  @override
  Future<void> buyerConfirmDelivery(String orderId, {String? notes}) async {
    try {
      await _supabase.rpc<dynamic>(
        'buyer_confirm_delivery',
        params: {'p_order_id': orderId, 'p_notes': notes},
      );
    } on PostgrestException catch (e) {
      throw ServerException(e.message);
    }
  }

  @override
  Future<void> buyerOpenDispute({
    required String orderId,
    required String category,
    required String description,
    required List<String> evidencePaths,
  }) async {
    try {
      await _supabase.rpc<dynamic>(
        'buyer_open_dispute',
        params: {
          'p_order_id': orderId,
          'p_category': category,
          'p_description': description,
          'p_evidence_paths': evidencePaths,
        },
      );
    } on PostgrestException catch (e) {
      throw ServerException(e.message);
    }
  }

  @override
  Future<void> recordManualRefundConfirmation({
    required String disputeId,
    required String proofPath,
    String? note,
  }) async {
    try {
      await _supabase.rpc<dynamic>(
        'record_manual_refund_confirmation',
        params: {
          'p_dispute_id': disputeId,
          'p_proof_path': proofPath,
          'p_note': note,
        },
      );
    } on PostgrestException catch (e) {
      throw ServerException(e.message);
    }
  }
}
