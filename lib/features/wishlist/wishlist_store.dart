import 'package:flutter/foundation.dart';

import '../catalog/models/product.dart';

class WishlistEntry {
  final String id;
  final Product? product;

  const WishlistEntry(this.id, this.product);
}

abstract interface class WishlistRepository {
  Future<List<WishlistEntry>> load(String userId);
  Future<void> setSaved(String userId, String id, bool saved);
}

class WishlistStore extends ChangeNotifier {
  final WishlistRepository _repository;
  final String userId;
  final _entries = <String, WishlistEntry>{};
  final _pending = <String>{};
  bool _disposed = false;
  bool loading = false;
  bool ready = false;
  Object? error;

  WishlistStore(this._repository, this.userId);

  List<WishlistEntry> get entries => _entries.values.toList(growable: false);
  int get count => _entries.length;
  bool contains(String id) => _entries.containsKey(id);
  bool pending(String id) => _pending.contains(id);

  Future<void> reload() async {
    if (loading || _pending.isNotEmpty || _disposed) return;
    loading = true;
    error = null;
    notifyListeners();
    try {
      final entries = await _repository.load(userId);
      if (_disposed) return;
      _entries
        ..clear()
        ..addEntries(entries.map((entry) => MapEntry(entry.id, entry)));
      ready = true;
    } catch (exception) {
      error = exception;
    } finally {
      loading = false;
      if (!_disposed) notifyListeners();
    }
  }

  Future<bool> setSaved(String id, bool saved, {Product? product}) async {
    if (_disposed || !ready || loading || contains(id) == saved) return false;
    if (!_pending.add(id)) return false;
    notifyListeners();
    try {
      await _repository.setSaved(userId, id, saved);
      if (_disposed) return false;
      if (saved) {
        _entries[id] = WishlistEntry(id, product);
      } else {
        _entries.remove(id);
      }
      return true;
    } finally {
      _pending.remove(id);
      if (!_disposed) notifyListeners();
    }
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
