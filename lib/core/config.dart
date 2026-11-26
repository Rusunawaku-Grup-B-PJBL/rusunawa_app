import 'package:flutter/foundation.dart';

abstract final class ApiConfig {
  static const _configuredBaseUrl = String.fromEnvironment('API_BASE_URL');
  static const _localDeviceBaseUrl = 'http://172.18.11.79:8001/api';

  static String get baseUrl {
    if (_configuredBaseUrl.isNotEmpty) {
      return _configuredBaseUrl;
    }

    if (kIsWeb) {
      return 'http://${Uri.base.host}:8001/api';
    }

    return _localDeviceBaseUrl;
  }
}
