/// Model Laporan Pelanggaran Konten di Loopin (Supabase / PostgreSQL `reports`)
class Report {
  final String id;
  final String reporterId;
  final String targetType; // 'product' atau 'user'
  final String? productId;
  final String? reportedUserId;
  final String targetLabel;
  final String reason;
  final String? description;
  final String status; // 'pending', 'reviewed', 'resolved', 'dismissed'
  final String? handledBy;
  final DateTime? handledAt;
  final String? resolutionNote;
  final DateTime createdAt;
  final DateTime updatedAt;

  const Report({
    required this.id,
    required this.reporterId,
    required this.targetType,
    this.productId,
    this.reportedUserId,
    required this.targetLabel,
    required this.reason,
    this.description,
    this.status = 'pending',
    this.handledBy,
    this.handledAt,
    this.resolutionNote,
    required this.createdAt,
    required this.updatedAt,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'reporter_id': reporterId,
      'target_type': targetType,
      'product_id': productId,
      'reported_user_id': reportedUserId,
      'target_label': targetLabel,
      'reason': reason,
      'description': description,
      'status': status,
      'handled_by': handledBy,
      'handled_at': handledAt?.toIso8601String(),
      'resolution_note': resolutionNote,
      'created_at': createdAt.toIso8601String(),
      'updated_at': updatedAt.toIso8601String(),
    };
  }

  static DateTime _parseDate(Object? val, [DateTime? defaultVal]) {
    if (val is DateTime) return val;
    if (val is String) {
      final parsed = DateTime.tryParse(val);
      if (parsed != null) return parsed;
    }
    return defaultVal ?? DateTime.now();
  }

  static DateTime? _parseNullableDate(Object? val) {
    if (val == null) return null;
    if (val is DateTime) return val;
    if (val is String) return DateTime.tryParse(val);
    return null;
  }

  factory Report.fromMap(String id, Map<String, dynamic> data) {
    return Report(
      id: (data['id'] as String?) ?? id,
      reporterId: (data['reporter_id'] as String?) ?? '',
      targetType: (data['target_type'] as String?) ?? 'product',
      productId: data['product_id'] as String?,
      reportedUserId: data['reported_user_id'] as String?,
      targetLabel: (data['target_label'] as String?) ?? '',
      reason: (data['reason'] as String?) ?? 'other',
      description: data['description'] as String?,
      status: (data['status'] as String?) ?? 'pending',
      handledBy: data['handled_by'] as String?,
      handledAt: _parseNullableDate(data['handled_at']),
      resolutionNote: data['resolution_note'] as String?,
      createdAt: _parseDate(data['created_at']),
      updatedAt: _parseDate(data['updated_at']),
    );
  }
}
