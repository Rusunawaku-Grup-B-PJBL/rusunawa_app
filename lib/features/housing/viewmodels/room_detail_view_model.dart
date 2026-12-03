import 'package:flutter/foundation.dart';

import '../../../core/network/api_exception.dart';
import '../../../core/view_model_support.dart';
import '../housing_repository.dart';
import '../models/room.dart';

class RoomDetailViewModel extends ChangeNotifier with SafeNotifier {
  RoomDetailViewModel(this._repository, this.roomId);

  final HousingRepository _repository;
  final int roomId;

  LoadStatus _status = LoadStatus.loading;
  Room? _room;
  String? _errorMessage;

  LoadStatus get status => _status;
  Room? get room => _room;
  String? get errorMessage => _errorMessage;

  Future<void> load() async {
    _status = LoadStatus.loading;
    _errorMessage = null;
    notifyListeners();
    try {
      _room = await _repository.fetchRoom(roomId);
      _status = LoadStatus.success;
    } on ApiException catch (error) {
      _status = LoadStatus.error;
      _errorMessage = error.message;
    } catch (_) {
      _status = LoadStatus.error;
      _errorMessage = 'Detail kamar belum dapat dimuat.';
    }
    notifyListeners();
  }
}