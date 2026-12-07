class PaymentProof {
  final String id;
  final String paymentId;
  final String orderId;
  final String buyerId;
  final String sellerId;
  final String proofImagePath;
  final int paidAmount;
  final DateTime paidAt;
  final String? notes;
  final String status; // 'submitted' | 'verified' | 'rejected'
  final String? verifiedBy;
  final DateTime? verifiedAt;
  final String? rejectionReason;
  final DateTime createdAt;

  const PaymentProof({
    required this.id,
    required this.paymentId,
    required this.orderId,
    required this.buyerId,
    required this.sellerId,
    required this.proofImagePath,
    required this.paidAmount,
    required this.paidAt,
    this.notes,
    this.status = 'submitted',
    this.verifiedBy,
    this.verifiedAt,
    this.rejectionReason,
    required this.createdAt,
  });

  bool get isSubmitted => status == 'submitted';
  bool get isVerified => status == 'verified';
  bool get isRejected => status == 'rejected';

  factory PaymentProof.fromMap(Map<String, dynamic> map) {
    return PaymentProof(
      id: (map['id'] as String?) ?? '',
      paymentId: (map['payment_id'] as String?) ?? '',
      orderId: (map['order_id'] as String?) ?? '',
      buyerId: (map['buyer_id'] as String?) ?? '',
      sellerId: (map['seller_id'] as String?) ?? '',
      proofImagePath: (map['proof_image_path'] as String?) ?? '',
      paidAmount: (map['paid_amount'] as num?)?.toInt() ?? 0,
      paidAt:
          DateTime.tryParse((map['paid_at'] as String?) ?? '') ??
          DateTime.now(),
      notes: map['notes'] as String?,
      status: (map['status'] as String?) ?? 'submitted',
      verifiedBy: map['verified_by'] as String?,
      verifiedAt: map['verified_at'] != null
          ? DateTime.tryParse(map['verified_at'] as String)
          : null,
      rejectionReason: map['rejection_reason'] as String?,
      createdAt:
          DateTime.tryParse((map['created_at'] as String?) ?? '') ??
          DateTime.now(),
    );
  }
}
