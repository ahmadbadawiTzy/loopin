/// Batasan bisnis dan konstanta aplikasi sesuai PRD F.3 dan AI.md C-11
class AppConstants {
  const AppConstants._();

  // Nama Aplikasi & Meta
  static const String appName = 'Loopin';
  static const String appTagline = 'Marketplace Pakaian Preloved';

  // Batas Input Produk
  static const int minTitleLength = 3;
  static const int maxTitleLength = 80;
  static const int minDescLength = 10;
  static const int maxDescLength = 1000;
  static const int minPrice = 1000;
  static const int maxPrice = 100000000;
  static const int minPhotos = 1;
  static const int maxPhotos = 5;
  static const int maxConditionNoteLength = 300;
  static const int maxSizeNoteLength = 50;

  // Batas Profil
  static const int minNameLength = 2;
  static const int maxNameLength = 60;
  static const int maxCityLength = 60;
  static const int minPasswordLength = 8;
  static const int maxReportDescLength = 500;
  static const int maxStatusReasonLength = 500;

  // Batas File Gambar
  static const int maxImageFileSize = 5 * 1024 * 1024; // 5 MB (Storage rule)
  static const int targetCompressedSize = 2 * 1024 * 1024; // 2 MB
  static const int targetImageMaxDimension = 1600;

  // Pagination & Debounce
  static const int catalogPageSize = 20;
  static const int searchDebounceMs = 400;

  // Tabel Database (Supabase)
  static const String colProfiles = 'profiles';
  static const String colSellerContacts = 'seller_contacts';
  static const String colCategories = 'categories';
  static const String colProducts = 'products';
  static const String colReports = 'reports';
  static const String colAdminLogs = 'admin_logs';

  // Seed Kategori Awal (DD-22)
  static const List<Map<String, dynamic>> defaultCategories = [
    {
      'id': 'atasan',
      'name': 'Atasan',
      'slug': 'atasan',
      'sort_order': 0,
      'is_active': true,
    },
    {
      'id': 'bawahan',
      'name': 'Bawahan',
      'slug': 'bawahan',
      'sort_order': 1,
      'is_active': true,
    },
    {
      'id': 'dress',
      'name': 'Dress',
      'slug': 'dress',
      'sort_order': 2,
      'is_active': true,
    },
    {
      'id': 'outerwear',
      'name': 'Outerwear',
      'slug': 'outerwear',
      'sort_order': 3,
      'is_active': true,
    },
    {
      'id': 'hijab',
      'name': 'Hijab',
      'slug': 'hijab',
      'sort_order': 4,
      'is_active': true,
    },
    {
      'id': 'aksesori',
      'name': 'Aksesori',
      'slug': 'aksesori',
      'sort_order': 5,
      'is_active': true,
    },
  ];

  // Ukuran Pakaian Baku
  static const List<String> sizes = [
    'xs',
    's',
    'm',
    'l',
    'xl',
    'xxl',
    'xxxl',
    'all_size',
    'other',
  ];

  // Kondisi Pakaian Baku
  static const List<String> conditions = ['like_new', 'good', 'fair'];

  // Status Ketersediaan (Penjual)
  static const String statusAvailable = 'available';
  static const String statusSold = 'sold';
  static const String statusHidden = 'hidden';

  // Status Moderasi (Admin)
  static const String modPending = 'pending';
  static const String modApproved = 'approved';
  static const String modRejected = 'rejected';
  static const String modSuspended = 'suspended';

  // Role Pengguna
  static const String roleUser = 'user';
  static const String roleAdmin = 'admin';

  // Status Akun
  static const String accountActive = 'active';
  static const String accountSuspended = 'suspended';

  // Status Transaksi Inti Loopin (7 Core States)
  static const String orderWaitingPayment = 'waiting_payment';
  static const String orderWaitingConfirmation = 'waiting_confirmation';
  static const String orderProcessing = 'processing';
  static const String orderShipped = 'shipped';
  static const String orderCompleted = 'completed';
  static const String orderCancelled = 'cancelled';
  static const String orderDisputed = 'disputed';

  // Kontak Bantuan Resmi Admin Loopin
  static const String adminSupportWhatsapp = '6289512429077';

  // Alasan Laporan
  static const List<String> reportReasons = [
    'spam',
    'fraud',
    'prohibited_item',
    'inappropriate_content',
    'wrong_info',
    'other',
  ];
}
