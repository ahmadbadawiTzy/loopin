import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

class BlockedSeller {
  final String sellerId;
  final String sellerName;
  final DateTime blockedAt;

  const BlockedSeller({
    required this.sellerId,
    required this.sellerName,
    required this.blockedAt,
  });

  Map<String, dynamic> toJson() => {
    'seller_id': sellerId,
    'seller_name': sellerName,
    'blocked_at': blockedAt.toIso8601String(),
  };

  factory BlockedSeller.fromJson(Map<String, dynamic> json) {
    return BlockedSeller(
      sellerId: json['seller_id'] as String? ?? '',
      sellerName: json['seller_name'] as String? ?? 'Penjual',
      blockedAt:
          DateTime.tryParse(json['blocked_at'] as String? ?? '') ??
          DateTime.fromMillisecondsSinceEpoch(0),
    );
  }
}

/// Menyimpan daftar penjual yang diblokir per akun secara lokal.
class BlockedUsersStore {
  static const _keyPrefix = 'loopin_blocked_sellers_';

  String _storageKey(String? uid) {
    final normalized = (uid == null || uid.trim().isEmpty)
        ? 'guest'
        : uid.trim();
    return '$_keyPrefix$normalized';
  }

  Future<List<BlockedSeller>> load(String? uid) async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_storageKey(uid));
    if (raw == null || raw.isEmpty) return const [];

    try {
      final decoded = jsonDecode(raw);
      if (decoded is! List) return const [];
      return decoded
          .whereType<Map<dynamic, dynamic>>()
          .map((e) => BlockedSeller.fromJson(Map<String, dynamic>.from(e)))
          .where((e) => e.sellerId.isNotEmpty)
          .toList();
    } catch (_) {
      return const [];
    }
  }

  Future<List<BlockedSeller>> blockSeller(
    String? uid, {
    required String sellerId,
    required String sellerName,
  }) async {
    final current = await load(uid);
    if (current.any((e) => e.sellerId == sellerId)) {
      return current;
    }

    final updated = [
      BlockedSeller(
        sellerId: sellerId,
        sellerName: sellerName.trim().isEmpty ? 'Penjual' : sellerName.trim(),
        blockedAt: DateTime.now(),
      ),
      ...current,
    ];
    await _save(uid, updated);
    return updated;
  }

  Future<List<BlockedSeller>> unblockSeller(
    String? uid,
    String sellerId,
  ) async {
    final current = await load(uid);
    final updated = current.where((e) => e.sellerId != sellerId).toList();
    await _save(uid, updated);
    return updated;
  }

  Future<void> _save(String? uid, List<BlockedSeller> items) async {
    final prefs = await SharedPreferences.getInstance();
    final encoded = jsonEncode(items.map((e) => e.toJson()).toList());
    await prefs.setString(_storageKey(uid), encoded);
  }
}
