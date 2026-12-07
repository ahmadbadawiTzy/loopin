class AdminDispute {
  final String id;
  final String orderId;
  final String orderNumber;
  final String productTitle;
  final int totalAmount;
  final String category;
  final String description;
  final String status;
  final List<String> evidencePaths;
  final String? adminDecision;
  final String manualRefundStatus; // 'none' | 'pending' | 'confirmed'
  final String? manualRefundProofPath;
  final String? manualRefundNote;
  final DateTime? manualRefundConfirmedAt;
  final DateTime createdAt;

  const AdminDispute({
    required this.id,
    required this.orderId,
    required this.orderNumber,
    required this.productTitle,
    required this.totalAmount,
    required this.category,
    required this.description,
    required this.status,
    this.evidencePaths = const [],
    this.adminDecision,
    this.manualRefundStatus = 'none',
    this.manualRefundProofPath,
    this.manualRefundNote,
    this.manualRefundConfirmedAt,
    required this.createdAt,
  });

  bool get isOpen => status == 'open' || status == 'under_review';
  bool get isCancelledDecision =>
      status == 'resolved_refund' || status == 'resolved_cancelled';
  bool get needsManualRefund =>
      isCancelledDecision && manualRefundStatus == 'pending';
  bool get isManualRefundConfirmed =>
      manualRefundStatus == 'confirmed' &&
      (manualRefundProofPath?.isNotEmpty ?? false);

  factory AdminDispute.fromMap(Map<String, dynamic> m) {
    final orderMap = m['orders'] as Map<String, dynamic>?;
    final rawPaths = (m['evidence_paths'] as List<dynamic>? ?? const [])
        .map((e) => e.toString())
        .where((e) => e.isNotEmpty)
        .toList();
    return AdminDispute(
      id: (m['id'] as String?) ?? '',
      orderId: (m['order_id'] as String?) ?? '',
      orderNumber: (orderMap?['order_number'] as String?) ?? '-',
      productTitle: (orderMap?['product_title'] as String?) ?? '-',
      totalAmount: (orderMap?['total_amount'] as num?)?.toInt() ?? 0,
      category: (m['category'] as String?) ?? '-',
      description: (m['description'] as String?) ?? '',
      status: (m['status'] as String?) ?? 'open',
      evidencePaths: rawPaths,
      adminDecision: m['admin_decision'] as String?,
      manualRefundStatus: (m['manual_refund_status'] as String?) ?? 'none',
      manualRefundProofPath: m['manual_refund_proof_path'] as String?,
      manualRefundNote: m['manual_refund_note'] as String?,
      manualRefundConfirmedAt: m['manual_refund_confirmed_at'] != null
          ? DateTime.tryParse(m['manual_refund_confirmed_at'] as String)
          : null,
      createdAt:
          DateTime.tryParse((m['created_at'] as String?) ?? '') ??
          DateTime.now(),
    );
  }
}

class AdminShipmentEvidenceItem {
  final String stage;
  final String url;

  const AdminShipmentEvidenceItem({required this.stage, required this.url});
}

class AdminOrderEvidence {
  final String orderId;
  final String? paymentStatus;
  final String? paymentProofUrl;
  final int? paymentPaidAmount;
  final String? paymentNotes;
  final String? courier;
  final String? trackingNumber;
  final List<AdminShipmentEvidenceItem> shipmentEvidence;
  final List<String> disputeEvidenceUrls;
  final String manualRefundStatus;
  final String? manualRefundProofUrl;
  final String? manualRefundNote;

  const AdminOrderEvidence({
    required this.orderId,
    this.paymentStatus,
    this.paymentProofUrl,
    this.paymentPaidAmount,
    this.paymentNotes,
    this.courier,
    this.trackingNumber,
    this.shipmentEvidence = const [],
    this.disputeEvidenceUrls = const [],
    this.manualRefundStatus = 'none',
    this.manualRefundProofUrl,
    this.manualRefundNote,
  });
}
