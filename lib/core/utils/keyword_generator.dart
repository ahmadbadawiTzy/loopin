/// Utilitas pembuat token kata kunci untuk pencarian katalog produk (PRD FR-CATALOG-002)
class KeywordGenerator {
  const KeywordGenerator._();

  /// Menghasilkan daftar kata kunci unik huruf kecil dari judul produk
  static List<String> generateKeywords(String title) {
    if (title.trim().isEmpty) return const [];

    // Bersihkan karakter khusus dan ubah ke huruf kecil
    final cleaned = title.toLowerCase().replaceAll(RegExp(r'[^a-z0-9\s]'), ' ');

    final tokens = cleaned
        .split(RegExp(r'\s+'))
        .where((token) => token.length >= 2)
        .toSet()
        .toList();

    return tokens;
  }
}
