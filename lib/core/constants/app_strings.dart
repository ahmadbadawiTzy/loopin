/// Teks antarmuka aplikasi dalam Bahasa Indonesia (AI.md C-12)
class AppStrings {
  const AppStrings._();

  // Umum
  static const String appName = 'Loopin';
  static const String cancel = 'Batal';
  static const String save = 'Simpan';
  static const String delete = 'Hapus';
  static const String confirm = 'Konfirmasi';
  static const String close = 'Tutup';
  static const String retry = 'Coba Lagi';
  static const String send = 'Kirim';
  static const String apply = 'Terapkan';
  static const String reset = 'Reset';
  static const String loading = 'Memuat...';
  static const String errorGeneric =
      'Terjadi kesalahan. Silakan coba beberapa saat lagi.';
  static const String errorNetwork =
      'Koneksi internet bermasalah. Periksa jaringan Anda.';
  static const String emptyData = 'Belum ada data untuk ditampilkan.';

  // Navigasi
  static const String navHome = 'Beranda';
  static const String navExplore = 'Jelajah';
  static const String navSell = 'Jual';
  static const String navMyProducts = 'Produk Saya';
  static const String navProfile = 'Profil';

  // Navigasi Admin
  static const String navAdminDashboard = 'Dashboard';
  static const String navAdminProducts = 'Produk';
  static const String navAdminReports = 'Laporan';
  static const String navAdminUsers = 'Pengguna';
  static const String navAdminCategories = 'Kategori';

  // Autentikasi
  static const String loginTitle = 'Masuk ke Loopin';
  static const String loginSubtitle =
      'Temukan dan jual pakaian preloved favoritmu';
  static const String registerTitle = 'Daftar Akun Baru';
  static const String registerSubtitle =
      'Mulai berjual-beli pakaian preloved dengan mudah';
  static const String emailLabel = 'Email';
  static const String emailHint = 'nama@email.com';
  static const String passwordLabel = 'Kata Sandi';
  static const String passwordHint = 'Minimal 8 karakter';
  static const String fullNameLabel = 'Nama Lengkap';
  static const String fullNameHint = 'Nama lengkap Anda';
  static const String loginButton = 'Masuk';
  static const String registerButton = 'Daftar';
  static const String forgotPassword = 'Lupa Kata Sandi?';
  static const String noAccount = 'Belum punya akun?';
  static const String haveAccount = 'Sudah punya akun?';
  static const String loginInvalid = 'Email atau kata sandi salah.';
  static const String accountSuspended = 'Akun Anda ditangguhkan oleh admin.';
  static const String logoutConfirmTitle = 'Keluar dari Loopin?';
  static const String logoutConfirmMessage =
      'Anda perlu masuk kembali untuk mengakses fitur akun.';
  static const String logout = 'Keluar';

  // Reset Password
  static const String resetPasswordTitle = 'Atur Ulang Kata Sandi';
  static const String resetPasswordDesc =
      'Masukkan email yang terdaftar untuk menerima tautan pemulihan kata sandi.';
  static const String sendResetEmail = 'Kirim Tautan Reset';
  static const String resetEmailSent =
      'Jika email terdaftar, tautan pemulihan telah dikirim ke kotak masuk Anda.';

  // Katalog & Pencarian
  static const String searchHint = 'Cari pakaian, merek, atau model...';
  static const String allCategories = 'Semua';
  static const String latestProducts = 'Produk Terbaru';
  static const String filterAndSort = 'Filter & Urutkan';
  static const String filterCategory = 'Kategori';
  static const String filterSize = 'Ukuran';
  static const String filterPrice = 'Rentang Harga';
  static const String minPrice = 'Harga Minimal';
  static const String maxPrice = 'Harga Maksimal';
  static const String sortLatest = 'Terbaru';
  static const String sortPriceLow = 'Harga Terendah';
  static const String sortPriceHigh = 'Harga Tertinggi';
  static const String noProductsFound =
      'Tidak ada pakaian yang cocok dengan pencarian atau filter.';

  // Detail Produk
  static const String productCondition = 'Kondisi Pakaian';
  static const String conditionNotes = 'Catatan Minus / Kondisi';
  static const String description = 'Deskripsi';
  static const String sellerInfo = 'Informasi Penjual';
  static const String contactSeller = 'Hubungi Penjual (WhatsApp)';
  static const String reportProduct = 'Laporkan Produk';
  static const String disclaimerTransaction =
      'Catatan: Transaksi, pembayaran, dan pengiriman pakaian disepakati langsung secara pribadi antara pembeli dan penjual melalui WhatsApp. Loopin tidak bertindak sebagai perantara transaksi.';
  static const String productUnavailable =
      'Produk ini tidak tersedia atau sedang ditinjau.';

  // Jual & Edit Produk
  static const String addProductTitle = 'Tambah Produk Jualan';
  static const String editProductTitle = 'Edit Produk';
  static const String productPhotos = 'Foto Pakaian (1–5 foto)';
  static const String addPhoto = 'Tambah Foto';
  static const String productTitleLabel = 'Judul Produk';
  static const String productTitleHint =
      'Contoh: Kemeja Flanel Uniqlo Merah Kotak';
  static const String categoryLabel = 'Kategori';
  static const String sizeLabel = 'Ukuran';
  static const String sizeNoteLabel = 'Catatan Ukuran (Opsional)';
  static const String conditionLabel = 'Kondisi';
  static const String conditionNoteLabel = 'Catatan Kondisi / Minus (Opsional)';
  static const String conditionNoteHint =
      'Sebutkan jika ada noda, kancing hilang, atau minus pemakaian';
  static const String priceLabel = 'Harga (Rupiah)';
  static const String priceHint = 'Contoh: 150000';
  static const String descriptionLabel = 'Deskripsi Lengkap';
  static const String descriptionHint =
      'Jelaskan bahan, kondisi, alasan dijual, dan detail pakaian lainnya';
  static const String saveProduct = 'Unggah Produk';
  static const String saveEditProduct = 'Simpan Perubahan';
  static const String productSubmitSuccess =
      'Produk berhasil diunggah dan sedang menunggu persetujuan admin.';
  static const String productEditWarning =
      'Perhatian: Mengubah informasi produk akan mengembalikan status moderasi menjadi Menunggu Persetujuan admin.';

  // Produk Saya
  static const String myProductsTitle = 'Produk Saya';
  static const String tabAll = 'Semua';
  static const String tabAvailable = 'Tersedia';
  static const String tabSold = 'Terjual';
  static const String tabHidden = 'Disembunyikan';
  static const String markAsSold = 'Tandai Terjual';
  static const String markAsAvailable = 'Kembalikan Tersedia';
  static const String hideProduct = 'Sembunyikan';
  static const String deleteProductConfirm =
      'Hapus produk ini secara permanen? Tindakan ini tidak dapat dibatalkan.';

  // Profil
  static const String profileTitle = 'Profil Pengguna';
  static const String whatsappLabel = 'Nomor WhatsApp';
  static const String whatsappHint = '08123456789 atau 628123456789';
  static const String whatsappHelper =
      'Wajib diisi sebelum dapat menjual produk. Format internasional diawali kode negara 62.';
  static const String cityLabel = 'Kota Domisili (Opsional)';
  static const String cityHint = 'Contoh: Jakarta Selatan, Bandung, Surabaya';
  static const String deleteAccount = 'Hapus Akun';
  static const String accountDeletionUnavailable =
      'Penghapusan akun permanen belum tersedia di aplikasi. Membuka informasi ini tidak mengubah akun atau sesi Anda.';
  static const String privacyPolicy = 'Kebijakan Privasi';
  static const String termsOfService = 'Syarat & Ketentuan';

  // Laporan
  static const String reportTitle = 'Laporkan Konten';
  static const String reportReasonLabel = 'Pilih Alasan Laporan';
  static const String reportDescLabel = 'Keterangan Tambahan (Opsional)';
  static const String reportSuccess =
      'Laporan Anda telah berhasil dikirim untuk ditinjau oleh admin.';

  // Admin
  static const String adminDashboardTitle = 'Panel Admin Loopin';
  static const String statPendingProducts = 'Menunggu Moderasi';
  static const String statApprovedProducts = 'Produk Tayang';
  static const String statActiveUsers = 'Pengguna Aktif';
  static const String statPendingReports = 'Laporan Terbuka';
  static const String approve = 'Setujui';
  static const String reject = 'Tolak';
  static const String suspend = 'Tangguhkan';
  static const String restore = 'Pulihkan';
  static const String reasonRequired = 'Alasan tindakan wajib diisi';
  static const String enterReasonHint = 'Masukkan alasan tindakan moderasi...';

  // Kondisi & Ukuran Labels
  static const String conditionLikeNew = 'Seperti Baru';
  static const String conditionGood = 'Baik';
  static const String conditionFair = 'Layak Pakai';

  static const String statusAvailableLabel = 'Tersedia';
  static const String statusSoldLabel = 'Terjual';
  static const String statusHiddenLabel = 'Disembunyikan';

  static const String modPendingLabel = 'Menunggu';
  static const String modApprovedLabel = 'Disetujui';
  static const String modRejectedLabel = 'Ditolak';
  static const String modSuspendedLabel = 'Ditangguhkan';
}
