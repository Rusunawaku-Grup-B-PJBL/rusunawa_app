import 'package:dio/dio.dart';

import '../storage/token_storage.dart';
import 'api_exception.dart';

class DioClient {
  DioClient({
    required TokenStorage tokenStorage,
    required String baseUrl,
    Dio? dio,
  }) : _tokenStorage = tokenStorage,
       _dio = dio ?? Dio() {
    _dio.options
      ..baseUrl = baseUrl.replaceFirst(RegExp(r'/+$'), '')
      ..connectTimeout = const Duration(seconds: 8)
      ..sendTimeout = const Duration(seconds: 30)
      ..receiveTimeout = const Duration(seconds: 30);
    _dio.options.headers['Accept'] = 'application/json';
    _dio.interceptors.add(
      InterceptorsWrapper(
        onRequest: (options, handler) async {
          try {
            if (options.extra['includeToken'] != false) {
              final token = await _tokenStorage.read();
              if (token != null && token.isNotEmpty) {
                options.headers['Authorization'] = 'Bearer $token';
              }
            }
            handler.next(options);
          } catch (error) {
            handler.reject(
              DioException(requestOptions: options, error: error),
            );
          }
        },
      ),
    );
  }

  final TokenStorage _tokenStorage;
  final Dio _dio;
  Future<void> Function()? unauthorizedHandler;

  Future<Map<String, dynamic>> request(
    String method,
    String path, {
    Object? data,
    bool includeToken = true,
  }) async {
    try {
      final response = await _dio.request<Object?>(
        path,
        data: data,
        options: Options(
          method: method,
          extra: {'includeToken': includeToken},
        ),
      );
      final body = response.data;
      if (body is Map<String, dynamic>) return body;
      throw ApiException(
        statusCode: response.statusCode,
        message: 'Format respons server tidak valid.',
      );
    } on DioException catch (error) {
      if (includeToken && error.response?.statusCode == 401) {
        await _handleUnauthorized(path);
      }
      throw _toApiException(error);
    }
  }

  Future<void> _handleUnauthorized(String path) async {
    if (path != '/me' && !await _sessionIsUnauthorized()) return;
    if (unauthorizedHandler case final handler?) {
      await handler();
    } else {
      await _tokenStorage.clear();
    }
  }

  Future<bool> _sessionIsUnauthorized() async {
    try {
      await _dio.get<Object?>('/me');
      return false;
    } on DioException catch (error) {
      return error.response?.statusCode == 401;
    }
  }

  ApiException _toApiException(DioException error) {
    final response = error.response;
    if (response == null) {
      if (error.error is FormatException) {
        return const ApiException(
          message: 'Server mengirim respons yang tidak dapat dibaca.',
        );
      }
      return const ApiException(
        message:
            'Tidak dapat terhubung ke server. Pastikan HP dan laptop berada di Wi-Fi yang sama dan alamat API benar.',
      );
    }

    final body = response.data;
    if (body is! Map) {
      return ApiException(
        statusCode: response.statusCode,
        message: 'Server mengirim respons yang tidak dapat dibaca.',
      );
    }

    final message = body['message'];
    return ApiException(
      statusCode: response.statusCode,
      message: message is String ? message : 'Permintaan gagal.',
      errors: _parseErrors(body['errors']),
    );
  }

  Map<String, List<String>> _parseErrors(Object? value) {
    if (value is! Map) return const {};
    return value.map(
      (key, messages) => MapEntry(
        '$key',
        messages is List
            ? messages.whereType<String>().toList()
            : [if (messages is String) messages],
      ),
    );
  }
}