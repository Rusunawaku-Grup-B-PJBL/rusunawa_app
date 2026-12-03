import 'package:flutter_test/flutter_test.dart';
import 'package:rusunawa_app/core/view_model_support.dart';
import 'package:rusunawa_app/features/housing/housing_repository.dart';
import 'package:rusunawa_app/features/housing/models/room.dart';
import 'package:rusunawa_app/features/housing/viewmodels/room_list_view_model.dart';

class _FakeHousing implements HousingRepository {
  _FakeHousing(this._onFetchRooms);

  final Future<List<Room>> Function() _onFetchRooms;

  @override
  Future<List<Room>> fetchRooms() => _onFetchRooms();

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  test('daftar kosong dari backend menghasilkan status empty', () async {
    final viewModel = RoomListViewModel(_FakeHousing(() async => <Room>[]));
    expect(viewModel.status, LoadStatus.loading);

    await viewModel.load();

    expect(viewModel.status, LoadStatus.empty);
  });

  test('gagal memuat menghasilkan error, Retry memuat ulang', () async {
    var offline = true;
    final viewModel = RoomListViewModel(
      _FakeHousing(() async {
        if (offline) throw Exception('server mati');
        return <Room>[];
      }),
    );

    await viewModel.load();
    expect(viewModel.status, LoadStatus.error);
    expect(viewModel.errorMessage, isNotNull);

    offline = false;
    await viewModel.load();
    expect(viewModel.status, LoadStatus.empty);
    expect(viewModel.errorMessage, isNull);
  });
}