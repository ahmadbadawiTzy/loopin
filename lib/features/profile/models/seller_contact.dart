/// Model kontak WhatsApp penjual di Loopin (Supabase / PostgreSQL `seller_contacts`)
class SellerContact {
  final String uid;
  final String whatsappNumber;
  final DateTime updatedAt;

  const SellerContact({
    required this.uid,
    required this.whatsappNumber,
    required this.updatedAt,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': uid,
      'whatsapp_number': whatsappNumber,
      'updated_at': updatedAt.toIso8601String(),
    };
  }

  factory SellerContact.fromMap(String id, Map<String, dynamic> data) {
    DateTime parsedDate;
    final rawDate = data['updated_at'];
    if (rawDate is DateTime) {
      parsedDate = rawDate;
    } else if (rawDate is String) {
      parsedDate = DateTime.tryParse(rawDate) ?? DateTime.now();
    } else {
      parsedDate = DateTime.now();
    }

    return SellerContact(
      uid: (data['id'] as String?) ?? id,
      whatsappNumber: (data['whatsapp_number'] as String?) ?? '',
      updatedAt: parsedDate,
    );
  }
}
