/// Model Kategori Pakaian di Loopin (Supabase / PostgreSQL `categories`)
class Category {
  final String id;
  final String name;
  final String slug;
  final int sortOrder;
  final bool isActive;
  final DateTime createdAt;
  final DateTime updatedAt;

  const Category({
    required this.id,
    required this.name,
    required this.slug,
    required this.sortOrder,
    this.isActive = true,
    required this.createdAt,
    required this.updatedAt,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'name': name,
      'slug': slug,
      'sort_order': sortOrder,
      'is_active': isActive,
      'created_at': createdAt.toIso8601String(),
      'updated_at': updatedAt.toIso8601String(),
    };
  }

  static DateTime _parseDate(Object? val) {
    if (val is DateTime) return val;
    if (val is String) {
      final parsed = DateTime.tryParse(val);
      if (parsed != null) return parsed;
    }
    return DateTime.now();
  }

  factory Category.fromMap(String id, Map<String, dynamic> data) {
    return Category(
      id: id,
      name: (data['name'] as String?) ?? '',
      slug: (data['slug'] as String?) ?? id,
      sortOrder: (data['sort_order'] as num?)?.toInt() ?? 0,
      isActive: (data['is_active'] as bool?) ?? true,
      createdAt: _parseDate(data['created_at']),
      updatedAt: _parseDate(data['updated_at'] ?? data['created_at']),
    );
  }
}
