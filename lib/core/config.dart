import 'package:flutter/foundation.dart';

abstract final class ApiConfig {
  // Semua opsional, diisi lewat --dart-define
  static const _configuredBaseUrl = String.fromEnvironment('API_BASE_URL');
  static const _configuredHost = String.fromEnvironment('API_HOST');
  static const _configuredPort = String.fromEnvironment(
    'API_PORT',
    defaultValue: '8000',
  );

  // IP laptop di Wi-Fi (default untuk HP fisik)
  static const _defaultDeviceHost = '172.18.11.79';

  static String get baseUrl {
    // 1. URL penuh (prioritas tertinggi), mis. server online
    if (_configuredBaseUrl.isNotEmpty) {
      return _configuredBaseUrl;
    }

    // 2. Chrome/Web: pakai host halaman, kecuali API_HOST diisi
    if (kIsWeb) {
      final host = _configuredHost.isNotEmpty ? _configuredHost : Uri.base.host;
      return 'http://$host:$_configuredPort/api';
    }

    // 3. HP/emulator: pakai API_HOST atau IP default
    final host = _configuredHost.isNotEmpty
        ? _configuredHost
        : _defaultDeviceHost;
    return 'http://$host:$_configuredPort/api';
  }
}
