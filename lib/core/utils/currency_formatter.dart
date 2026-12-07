import 'package:intl/intl.dart';

/// Utilitas pemformatan mata uang Rupiah terstandar
class CurrencyFormatter {
  const CurrencyFormatter._();

  static final NumberFormat _formatter = NumberFormat.currency(
    locale: 'id_ID',
    symbol: 'Rp ',
    decimalDigits: 0,
  );

  /// Memformat angka integer menjadi string Rupiah (misal: 150000 -> "Rp 150.000")
  static String format(num amount) {
    return _formatter.format(amount).replaceAll(',00', '').trim();
  }

  /// Memformat angka integer menjadi format singkat (misal: 150000 -> "150rb" atau "150k")
  static String formatCompact(num amount) {
    if (amount >= 1000000) {
      final millions = amount / 1000000;
      return 'Rp ${millions.toStringAsFixed(millions.truncateToDouble() == millions ? 0 : 1)}jt';
    } else if (amount >= 1000) {
      final thousands = amount / 1000;
      return 'Rp ${thousands.toStringAsFixed(thousands.truncateToDouble() == thousands ? 0 : 1)}rb';
    }
    return format(amount);
  }

  /// Mengubah string berformat Rupiah menjadi integer (misal: "Rp 50.000" -> 50000)
  static int parse(String input) {
    final clean = input.replaceAll(RegExp(r'\D'), '');
    return int.tryParse(clean) ?? 0;
  }
}
