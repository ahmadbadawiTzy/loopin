import '../../../core/constants/app_constants.dart';

/// Model profil pengguna di Loopin (Supabase / PostgreSQL `profiles`)
class UserProfile {
  final String uid;
  final String fullName;
  final String email;
  final String? city;
  final String? avatarUrl;
  final String role;
  final String accountStatus;
  final String? statusReason;
  final String? statusChangedBy;
  final DateTime? statusChangedAt;
  final DateTime createdAt;
  final DateTime updatedAt;

  const UserProfile({
    required this.uid,
    required this.fullName,
    required this.email,
    this.city,
    this.avatarUrl,
    this.role = AppConstants.roleUser,
    this.accountStatus = AppConstants.accountActive,
    this.statusReason,
    this.statusChangedBy,
    this.statusChangedAt,
    required this.createdAt,
    required this.updatedAt,
  });

  String get id => uid;

  bool get isAdmin => role == AppConstants.roleAdmin;
  bool get isActive => accountStatus == AppConstants.accountActive;
  bool get isSuspended => accountStatus == AppConstants.accountSuspended;

  UserProfile copyWith({
    String? fullName,
    String? email,
    String? city,
    String? avatarUrl,
    String? role,
    String? accountStatus,
    String? statusReason,
    String? statusChangedBy,
    DateTime? statusChangedAt,
    DateTime? updatedAt,
  }) {
    return UserProfile(
      uid: uid,
      fullName: fullName ?? this.fullName,
      email: email ?? this.email,
      city: city ?? this.city,
      avatarUrl: avatarUrl ?? this.avatarUrl,
      role: role ?? this.role,
      accountStatus: accountStatus ?? this.accountStatus,
      statusReason: statusReason ?? this.statusReason,
      statusChangedBy: statusChangedBy ?? this.statusChangedBy,
      statusChangedAt: statusChangedAt ?? this.statusChangedAt,
      createdAt: createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': uid,
      'full_name': fullName,
      'email': email,
      'city': city,
      'avatar_url': avatarUrl,
      'role': role,
      'account_status': accountStatus,
      'status_reason': statusReason,
      'status_changed_by': statusChangedBy,
      'status_changed_at': statusChangedAt?.toIso8601String(),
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

  factory UserProfile.fromMap(String id, Map<String, dynamic> data) {
    return UserProfile(
      uid: (data['id'] as String?) ?? id,
      fullName: (data['full_name'] as String?) ?? '',
      email: (data['email'] as String?) ?? '',
      city: data['city'] as String?,
      avatarUrl: data['avatar_url'] as String?,
      role: (data['role'] as String?) ?? AppConstants.roleUser,
      accountStatus:
          (data['account_status'] as String?) ?? AppConstants.accountActive,
      statusReason: data['status_reason'] as String?,
      statusChangedBy: data['status_changed_by'] as String?,
      statusChangedAt: _parseNullableDate(data['status_changed_at']),
      createdAt: _parseDate(data['created_at']),
      updatedAt: _parseDate(data['updated_at']),
    );
  }
}
