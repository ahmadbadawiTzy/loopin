import '../../../../core/constants/app_constants.dart';

class Order {
  final String id;
  final String orderNumber;
  final String? checkoutGroupId;
  final String productId;
  final String buyerId;
  final String sellerId;
  final String productTitle;
  final int productPrice;
  final String? productImageUrl;
  final int quantity;
  final int subtotal;
  final int shippingCost;
  final int serviceFee;
  final int discountAmount;
  final int totalAmount;
  final String paymentMethod;
  final String? paymentMethodId;
  final Map<String, dynamic>? paymentMethodSnapshot;
  final String? recipientName;
  final String? recipientPhone;
  final String shippingAddress;
  final String? courier;
  final String? notes;
  final String status;
  final String? cancellationReason;
  final String? rejectionReason;
  final DateTime createdAt;
  final DateTime updatedAt;
  final DateTime? confirmedAt;
  final DateTime? completedAt;
  final DateTime? paymentExpiresAt;
  final DateTime? paidAt;
  final DateTime? shippedAt;
  final DateTime? deliveredAt;
  final DateTime? inspectionDeadlineAt;
  final DateTime? disputedAt;

  const Order({
    required this.id,
    required this.orderNumber,
    this.checkoutGroupId,
    required this.productId,
    required this.buyerId,
    required this.sellerId,
    required this.productTitle,
    required this.productPrice,
    this.productImageUrl,
    this.quantity = 1,
    required this.subtotal,
    this.shippingCost = 0,
    this.serviceFee = 0,
    this.discountAmount = 0,
    required this.totalAmount,
    this.paymentMethod = 'direct_agreement',
    this.paymentMethodId,
    this.paymentMethodSnapshot,
    this.recipientName,
    this.recipientPhone,
    required this.shippingAddress,
    this.courier,
    this.notes,
    this.status = AppConstants.orderWaitingPayment,
    this.cancellationReason,
    this.rejectionReason,
    required this.createdAt,
    required this.updatedAt,
    this.confirmedAt,
    this.completedAt,
    this.paymentExpiresAt,
    this.paidAt,
    this.shippedAt,
    this.deliveredAt,
    this.inspectionDeadlineAt,
    this.disputedAt,
  });

  bool get isWaitingPayment =>
      status == AppConstants.orderWaitingPayment ||
      status == 'pending_payment' ||
      status == 'payment_rejected' ||
      status == 'pending_confirmation';
  bool get isWaitingConfirmation =>
      status == AppConstants.orderWaitingConfirmation ||
      status == 'payment_verification';
  bool get isProcessing =>
      status == AppConstants.orderProcessing ||
      status == 'paid' ||
      status == 'confirmed' ||
      status == 'ready_for_pickup';
  bool get isShipped =>
      status == AppConstants.orderShipped || status == 'delivered';
  bool get isCompleted => status == AppConstants.orderCompleted;
  bool get isCancelled =>
      status == AppConstants.orderCancelled ||
      status == 'payment_expired' ||
      status == 'rejected' ||
      status == 'refunded';
  bool get isDisputed =>
      status == AppConstants.orderDisputed || status == 'refund_pending';

  factory Order.fromMap(String id, Map<String, dynamic> data) {
    return Order(
      id: id,
      orderNumber: (data['order_number'] as String?) ?? id,
      checkoutGroupId: data['checkout_group_id'] as String?,
      productId: (data['product_id'] as String?) ?? '',
      buyerId: (data['buyer_id'] as String?) ?? '',
      sellerId: (data['seller_id'] as String?) ?? '',
      productTitle: (data['product_title'] as String?) ?? '',
      productPrice: (data['product_price'] as num?)?.toInt() ?? 0,
      productImageUrl: data['product_image_url'] as String?,
      quantity: (data['quantity'] as num?)?.toInt() ?? 1,
      subtotal: (data['subtotal'] as num?)?.toInt() ?? 0,
      shippingCost: (data['shipping_cost'] as num?)?.toInt() ?? 0,
      serviceFee: (data['service_fee'] as num?)?.toInt() ?? 0,
      discountAmount: (data['discount_amount'] as num?)?.toInt() ?? 0,
      totalAmount: (data['total_amount'] as num?)?.toInt() ?? 0,
      paymentMethod: (data['payment_method'] as String?) ?? 'manual_transfer',
      paymentMethodId: data['payment_method_id'] as String?,
      paymentMethodSnapshot: data['payment_method_snapshot'] is Map
          ? Map<String, dynamic>.from(data['payment_method_snapshot'] as Map)
          : null,
      recipientName: data['recipient_name'] as String?,
      recipientPhone: data['recipient_phone'] as String?,
      shippingAddress: (data['shipping_address'] as String?) ?? '',
      courier: data['courier'] as String?,
      notes: data['notes'] as String?,
      status: (data['status'] as String?) ?? AppConstants.orderWaitingPayment,
      cancellationReason: data['cancellation_reason'] as String?,
      rejectionReason: data['rejection_reason'] as String?,
      createdAt: _parseDate(data['created_at']),
      updatedAt: _parseDate(data['updated_at']),
      confirmedAt: _parseNullableDate(data['confirmed_at']),
      completedAt: _parseNullableDate(data['completed_at']),
      paymentExpiresAt: _parseNullableDate(data['payment_expires_at']),
      paidAt: _parseNullableDate(data['paid_at']),
      shippedAt: _parseNullableDate(data['shipped_at']),
      deliveredAt: _parseNullableDate(data['delivered_at']),
      inspectionDeadlineAt: _parseNullableDate(data['inspection_deadline_at']),
      disputedAt: _parseNullableDate(data['disputed_at']),
    );
  }

  static DateTime _parseDate(Object? val) {
    if (val is DateTime) return val;
    if (val is String) {
      final parsed = DateTime.tryParse(val);
      if (parsed != null) return parsed;
    }
    return DateTime.now();
  }

  static DateTime? _parseNullableDate(Object? val) {
    if (val == null) return null;
    if (val is DateTime) return val;
    if (val is String) return DateTime.tryParse(val);
    return null;
  }
}
