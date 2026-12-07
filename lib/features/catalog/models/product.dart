import '../../../core/constants/app_constants.dart';

/// Model Gambar Produk
class ProductImage {
  final String storagePath;
  final String downloadUrl;
  final int sortOrder;

  const ProductImage({
    required this.storagePath,
    required this.downloadUrl,
    required this.sortOrder,
  });

  Map<String, dynamic> toMap() {
    return {
      'storage_path': storagePath,
      'download_url': downloadUrl,
      'sort_order': sortOrder,
    };
  }

  factory ProductImage.fromMap(Map<String, dynamic> map) {
    return ProductImage(
      storagePath: (map['storage_path'] as String?) ?? '',
      downloadUrl: (map['download_url'] as String?) ?? '',
      sortOrder: (map['sort_order'] as num?)?.toInt() ?? 0,
    );
  }
}

/// Model Produk Pakaian di Loopin (Supabase / PostgreSQL `products`)
class Product {
  final String id;
  final String sellerId;
  final String sellerName;
  final String? sellerCity;
  final String categoryId;
  final String categoryName;
  final String title;
  final String? brand;
  final int stockQuantity;
  final List<String> searchKeywords;
  final String description;
  final int price;
  final String size;
  final String? sizeNote;
  final String condition;
  final String? conditionNote;
  final String status;
  final String moderationStatus;
  final String? moderationReason;
  final String? moderatedBy;
  final DateTime? moderatedAt;
  final DateTime? soldAt;
  final List<ProductImage> images;
  final DateTime createdAt;
  final DateTime updatedAt;

  const Product({
    required this.id,
    required this.sellerId,
    required this.sellerName,
    this.sellerCity,
    required this.categoryId,
    required this.categoryName,
    required this.title,
    this.brand,
    this.stockQuantity = 1,
    required this.searchKeywords,
    required this.description,
    required this.price,
    required this.size,
    this.sizeNote,
    required this.condition,
    this.conditionNote,
    this.status = AppConstants.statusAvailable,
    this.moderationStatus = AppConstants.modPending,
    this.moderationReason,
    this.moderatedBy,
    this.moderatedAt,
    this.soldAt,
    required this.images,
    required this.createdAt,
    required this.updatedAt,
  });

  bool get isApproved => moderationStatus == AppConstants.modApproved;
  bool get isPending => moderationStatus == AppConstants.modPending;
  bool get isRejected => moderationStatus == AppConstants.modRejected;
  bool get isSuspended => moderationStatus == AppConstants.modSuspended;
  bool get isAvailable => status == AppConstants.statusAvailable;
  bool get isSold => status == AppConstants.statusSold;
  bool get isHidden => status == AppConstants.statusHidden;
  bool get isPublic => isApproved && isAvailable;

  String? get primaryImageUrl =>
      images.isNotEmpty ? images.first.downloadUrl : null;

  Product copyWith({
    String? title,
    String? brand,
    int? stockQuantity,
    String? description,
    int? price,
    String? categoryId,
    String? categoryName,
    String? size,
    String? sizeNote,
    String? condition,
    String? conditionNote,
    String? status,
    String? moderationStatus,
    String? moderationReason,
    String? moderatedBy,
    DateTime? moderatedAt,
    DateTime? soldAt,
    List<ProductImage>? images,
    List<String>? searchKeywords,
    DateTime? updatedAt,
  }) {
    return Product(
      id: id,
      sellerId: sellerId,
      sellerName: sellerName,
      sellerCity: sellerCity,
      categoryId: categoryId ?? this.categoryId,
      categoryName: categoryName ?? this.categoryName,
      title: title ?? this.title,
      brand: brand ?? this.brand,
      stockQuantity: stockQuantity ?? this.stockQuantity,
      searchKeywords: searchKeywords ?? this.searchKeywords,
      description: description ?? this.description,
      price: price ?? this.price,
      size: size ?? this.size,
      sizeNote: sizeNote ?? this.sizeNote,
      condition: condition ?? this.condition,
      conditionNote: conditionNote ?? this.conditionNote,
      status: status ?? this.status,
      moderationStatus: moderationStatus ?? this.moderationStatus,
      moderationReason: moderationReason ?? this.moderationReason,
      moderatedBy: moderatedBy ?? this.moderatedBy,
      moderatedAt: moderatedAt ?? this.moderatedAt,
      soldAt: soldAt ?? this.soldAt,
      images: images ?? this.images,
      createdAt: createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'seller_id': sellerId,
      'seller_name': sellerName,
      'seller_city': sellerCity,
      'category_id': categoryId,
      'category_name': categoryName,
      'title': title,
      'brand': brand,
      'stock_quantity': stockQuantity,
      'description': description,
      'price': price,
      'size': size,
      'size_notes': sizeNote,
      'condition': condition,
      'condition_notes': conditionNote,
      'status': status,
      'moderation_status': moderationStatus,
      'moderation_reason': moderationReason,
      'moderated_by': moderatedBy,
      'moderated_at': moderatedAt?.toIso8601String(),
      'sold_at': soldAt?.toIso8601String(),
      'search_keywords': searchKeywords,
      'images': images.map((e) => e.toMap()).toList(),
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

  factory Product.fromMap(String id, Map<String, dynamic> data) {
    final rawImages =
        data['product_images'] as List<dynamic>? ??
        data['images'] as List<dynamic>? ??
        [];
    final imageList = rawImages
        .map((e) => ProductImage.fromMap(Map<String, dynamic>.from(e as Map)))
        .toList();
    imageList.sort((a, b) => a.sortOrder.compareTo(b.sortOrder));

    final rawKeywords = data['search_keywords'] as List<dynamic>? ?? [];
    final keywords = rawKeywords.map((e) => e.toString()).toList();

    final sellerProfile = data['profiles'] as Map<String, dynamic>?;
    final resolvedSellerName = sellerProfile != null
        ? (sellerProfile['full_name'] as String? ?? '')
        : ((data['seller_name'] as String?) ?? '');
    final resolvedSellerCity = sellerProfile != null
        ? (sellerProfile['city'] as String?)
        : (data['seller_city'] as String?);

    final categoryData = data['categories'] as Map<String, dynamic>?;
    final resolvedCategoryName = categoryData != null
        ? (categoryData['name'] as String? ?? '')
        : ((data['category_name'] as String?) ?? '');

    return Product(
      id: id,
      sellerId: (data['seller_id'] as String?) ?? '',
      sellerName: resolvedSellerName,
      sellerCity: resolvedSellerCity,
      categoryId: (data['category_id'] as String?) ?? '',
      categoryName: resolvedCategoryName,
      title: (data['title'] as String?) ?? '',
      brand: data['brand'] as String?,
      stockQuantity: (data['stock_quantity'] as num?)?.toInt() ?? 1,
      searchKeywords: keywords,
      description: (data['description'] as String?) ?? '',
      price: (data['price'] as num?)?.toInt() ?? 0,
      size: (data['size'] as String?) ?? 'all_size',
      sizeNote: (data['size_notes'] ?? data['size_note']) as String?,
      condition: (data['condition'] as String?) ?? 'good',
      conditionNote:
          (data['condition_notes'] ?? data['condition_note']) as String?,
      status: (data['status'] as String?) ?? AppConstants.statusAvailable,
      moderationStatus:
          (data['moderation_status'] as String?) ?? AppConstants.modPending,
      moderationReason: data['moderation_reason'] as String?,
      moderatedBy: data['moderated_by'] as String?,
      moderatedAt: _parseNullableDate(data['moderated_at']),
      soldAt: _parseNullableDate(data['sold_at']),
      images: imageList,
      createdAt: _parseDate(data['created_at']),
      updatedAt: _parseDate(data['updated_at']),
    );
  }
}
