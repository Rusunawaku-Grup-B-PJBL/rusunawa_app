import 'package:flutter/foundation.dart';

import '../../../core/network/api_exception.dart';
import '../../../core/view_model_support.dart';
import '../../resident/resident_repository.dart';
import '../models/announcement.dart';
import '../models/room.dart';

class HomeViewModel extends ChangeNotifier {
  HomeViewModel(this._repository);

  final ResidentRepository _repository;

  LoadStatus _status = LoadStatus.loading;
  List<Room> _rooms = const [];
  List<Announcement> _announcements = const [];
  String? _errorMessage;
  int _requestId = 0;
  bool _disposed = false;

  LoadStatus get status => _status;
  List<Room> get rooms => _rooms;
  List<Announcement> get announcements => _announcements;
  String? get errorMessage => _errorMessage;

  List<Announcement> get unreadAnnouncements =>
      _announcements.where((a) => !a.isRead).toList();

  int get availableRooms => _rooms.where((r) => r.remainingSlots > 0).length;

  /// Muat awal atau Coba lagi: tampilkan loading.
  Future<void> load() async {
    _status = LoadStatus.loading;
    _errorMessage = null;
    _notify();
    await _fetch();
  }

  /// Pull-to-refresh: data lama tetap tampil sampai data baru datang.
  Future<void> refresh() => _fetch();

  Future<void> _fetch() async {
    final requestId = ++_requestId;
    try {
      final results = await Future.wait([
        _repository.fetchRooms(),
        _repository.fetchAnnouncements(),
      ]);
      if (_disposed || requestId != _requestId) return;
      _rooms = results[0] as List<Room>;
      _announcements = results[1] as List<Announcement>;
      _errorMessage = null;
      _status = LoadStatus.success;
    } catch (error) {
      if (_disposed || requestId != _requestId) return;
      _errorMessage = error is ApiException
          ? error.message
          : 'Data belum dapat dimuat. Periksa koneksi lalu coba lagi.';
      _status = LoadStatus.error;
    }
    _notify();
  }

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}