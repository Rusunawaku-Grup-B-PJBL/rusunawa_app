import 'package:flutter/foundation.dart';

import '../../../core/network/api_exception.dart';
import '../../../core/view_model_support.dart';
import '../housing_repository.dart';
import '../models/room.dart';

class RoomListViewModel extends ChangeNotifier with SafeNotifier {
  RoomListViewModel(this._repository);

  static const filters = <String>[
    'Semua',
    'Putra',
    'Putri',
    'Tersedia',
    'Lantai 1',
    'Lantai 2',
  ];

  final HousingRepository _repository;

  LoadStatus _status = LoadStatus.loading;
  List<Room> _rooms = const [];
  String? _errorMessage;
  String _selectedFilter = 'Semua';
  String _searchQuery = '';

  LoadStatus get status => _status;
  List<Room> get rooms => _rooms;
  String? get errorMessage => _errorMessage;
  String get selectedFilter => _selectedFilter;
  String get searchQuery => _searchQuery;
  bool get hasActiveFilter => _selectedFilter != 'Semua' || _searchQuery.isNotEmpty;

  List<Room> get filteredRooms {
    final query = _searchQuery.toLowerCase();
    return _rooms.where((room) {
      if (query.isNotEmpty) {
        final matchName = room.name.toLowerCase().contains(query);
        final matchCode = room.code.toLowerCase().contains(query);
        final matchGender = room.genderLabel.toLowerCase().contains(query);
        if (!matchName && !matchCode && !matchGender) return false;
      }

      switch (_selectedFilter) {
        case 'Putra':
          return room.gender.toLowerCase().contains('putra');
        case 'Putri':
          return room.gender.toLowerCase().contains('putri');
        case 'Tersedia':
          return room.remainingSlots > 0;
        case 'Lantai 1':
          return room.floor == 1;
        case 'Lantai 2':
          return room.floor == 2;
        default:
          return true;
      }
    }).toList(growable: false);
  }

  /// Muat awal dan Retry: menampilkan loading layar penuh.
  Future<void> load() async {
    _status = LoadStatus.loading;
    _errorMessage = null;
    notifyListeners();
    await _fetch();
  }

  /// Pull-to-refresh: data lama tetap tampil selama memuat.
  Future<void> refresh() => _fetch();

  void setFilter(String filter) {
    _selectedFilter = filter;
    notifyListeners();
  }

  void setSearch(String query) {
    _searchQuery = query;
    notifyListeners();
  }

  void resetFilters() {
    _selectedFilter = 'Semua';
    _searchQuery = '';
    notifyListeners();
  }

  Future<void> _fetch() async {
    try {
      final rooms = await _repository.fetchRooms();
      _rooms = rooms;
      _status = rooms.isEmpty ? LoadStatus.empty : LoadStatus.success;
      _errorMessage = null;
    } on ApiException catch (error) {
      _status = LoadStatus.error;
      _errorMessage = error.message;
    } catch (_) {
      _status = LoadStatus.error;
      _errorMessage = 'Daftar kamar belum dapat dimuat.';
    }
    notifyListeners();
  }
}