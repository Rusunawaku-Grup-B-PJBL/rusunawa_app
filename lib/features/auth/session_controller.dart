import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

import '../../core/models/app_user.dart';
import '../../core/network/api_exception.dart';
import 'auth_repository.dart';

enum SessionStatus { checking, signedOut, signedIn, unavailable }

class SessionController extends ChangeNotifier {
  SessionController({
    required AuthRepository repository,
    this._restoreTimeout = const Duration(seconds: 12),
  }) : _api = repository {
    _api.setUnauthorizedHandler(_handleUnauthorized);
  }

  final AuthRepository _api;
  final Duration _restoreTimeout;

  SessionStatus _status = SessionStatus.checking;
  AppUser? _user;
  String? _restoreError;

  SessionStatus get status => _status;
  AppUser? get user => _user;
  String? get restoreError => _restoreError;

  Future<void> restore() async {
    if (_status != SessionStatus.checking) {
      _status = SessionStatus.checking;
      _restoreError = null;
      notifyListeners();
    }

    try {
      final token = await _api.readToken().timeout(_restoreTimeout);
      if (token == null || token.isEmpty) {
        _setSignedOut();
        return;
      }

      _setSignedIn(await _api.me().timeout(_restoreTimeout));
    } on ApiException catch (error) {
      if (error.statusCode == 401) {
        _setSignedOut();
      } else {
        _setUnavailable(error.message);
      }
    } on TimeoutException {
      _setUnavailable(
        'Pemeriksaan sesi terlalu lama. Periksa koneksi server, atau lanjut ke halaman masuk.',
      );
    } on PlatformException catch (error) {
      _setUnavailable(error.message ?? 'Penyimpanan sesi tidak dapat diakses.');
    } catch (error, stackTrace) {
      debugPrint('Gagal memulihkan sesi: $error');
      debugPrintStack(stackTrace: stackTrace);
      _setUnavailable(
        'Sesi tidak dapat diperiksa. Coba lagi atau lanjut ke halaman masuk.',
      );
    }
  }

  Future<void> login({required String email, required String password}) async {
    final result = await _api.login(email: email, password: password);
    await _api.saveToken(result.token);
    _setSignedIn(result.user);
  }

  Future<void> register({
    required String name,
    required String nim,
    required String email,
    required String phone,
    required String password,
    required String passwordConfirmation,
  }) async {
    await _api.register(
      name: name,
      nim: nim,
      email: email,
      phone: phone,
      password: password,
      passwordConfirmation: passwordConfirmation,
    );
    await _api.clearToken();
    _setSignedOut();
  }

  Future<void> signOut() async {
    await _api.clearToken();
    _setSignedOut();
  }

  void _setSignedOut() {
    _user = null;
    _status = SessionStatus.signedOut;
    notifyListeners();
  }

  void _setSignedIn(AppUser user) {
    _user = user;
    _status = SessionStatus.signedIn;
    _restoreError = null;
    notifyListeners();
  }

  void _setUnavailable(String message) {
    _user = null;
    _status = SessionStatus.unavailable;
    _restoreError = message;
    notifyListeners();
  }

  Future<void> _handleUnauthorized() async {
    await _api.clearToken();
    _setSignedOut();
  }
}
