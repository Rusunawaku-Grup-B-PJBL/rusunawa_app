import 'package:flutter/foundation.dart';

/// Status layar yang memuat data dari API.
enum LoadStatus { loading, success, empty, error }

/// Mencegah notifyListeners() dipanggil setelah ViewModel di-dispose
/// (misalnya saat request selesai tetapi layar sudah ditutup).
mixin SafeNotifier on ChangeNotifier {
  bool _disposed = false;

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }

  @override
  void notifyListeners() {
    if (!_disposed) super.notifyListeners();
  }
}