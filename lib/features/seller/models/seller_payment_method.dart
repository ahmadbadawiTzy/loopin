class SellerPaymentMethod {
  final String id;
  final String sellerId;
  final String methodType; // 'qris' | 'bank_transfer' | 'e_wallet' | 'other'
  final String methodName;
  final String? bankName;
  final String? accountNumber;
  final String? accountHolder;
  final String? qrisImagePath;
  final String? instructions;
  final bool isActive;
  final int sortOrder;
  final DateTime createdAt;

  const SellerPaymentMethod({
    required this.id,
    required this.sellerId,
    required this.methodType,
    required this.methodName,
    this.bankName,
    this.accountNumber,
    this.accountHolder,
    this.qrisImagePath,
    this.instructions,
    this.isActive = true,
    this.sortOrder = 0,
    required this.createdAt,
  });

  bool get isQris => methodType == 'qris';
  bool get isBankTransfer => methodType == 'bank_transfer';

  factory SellerPaymentMethod.fromMap(Map<String, dynamic> map) {
    return SellerPaymentMethod(
      id: (map['id'] as String?) ?? '',
      sellerId: (map['seller_id'] as String?) ?? '',
      methodType: (map['method_type'] as String?) ?? 'bank_transfer',
      methodName: (map['method_name'] as String?) ?? '',
      bankName: map['bank_name'] as String?,
      accountNumber: map['account_number'] as String?,
      accountHolder: map['account_holder'] as String?,
      qrisImagePath: map['qris_image_path'] as String?,
      instructions: map['instructions'] as String?,
      isActive: (map['is_active'] as bool?) ?? true,
      sortOrder: (map['sort_order'] as num?)?.toInt() ?? 0,
      createdAt:
          DateTime.tryParse((map['created_at'] as String?) ?? '') ??
          DateTime.now(),
    );
  }

  Map<String, dynamic> toSnapshotMap() {
    return {
      'id': id,
      'method_type': methodType,
      'method_name': methodName,
      'bank_name': bankName,
      'account_number': accountNumber,
      'account_holder': accountHolder,
      'qris_image_path': qrisImagePath,
      'instructions': instructions,
    };
  }
}
