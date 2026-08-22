import 'package:dio/dio.dart';

import '../config/app_config.dart';

class ApiClient {
  ApiClient({Dio? dio}) : _dio = dio ?? Dio(_defaultOptions);

  final Dio _dio;

  static BaseOptions get _defaultOptions => BaseOptions(
        baseUrl: AppConfig.apiBaseUrl,
        connectTimeout: const Duration(seconds: 10),
        receiveTimeout: const Duration(seconds: 15),
        headers: {
          'Accept': 'application/json',
          'Content-Type': 'application/json',
        },
      );

  Future<Map<String, dynamic>> getJson(
    String path, {
    Map<String, dynamic>? queryParameters,
  }) async {
    final response = await _dio.get<Map<String, dynamic>>(
      path,
      queryParameters: queryParameters,
    );
    return response.data ?? {};
  }

  Future<Map<String, dynamic>> postJson(
    String path, {
    Map<String, dynamic>? body,
    Options? options,
  }) async {
    final response = await _dio.post<Map<String, dynamic>>(
      path,
      data: body,
      options: options,
    );
    return response.data ?? {};
  }

  Future<Map<String, dynamic>> putJson(
    String path, {
    Map<String, dynamic>? body,
    Options? options,
  }) async {
    final response = await _dio.put<Map<String, dynamic>>(
      path,
      data: body,
      options: options,
    );
    return response.data ?? {};
  }

  Future<Map<String, dynamic>> deleteJson(
    String path, {
    Options? options,
  }) async {
    final response = await _dio.delete<Map<String, dynamic>>(
      path,
      options: options,
    );
    return response.data ?? {};
  }

  Dio get dio => _dio;
}

class ApiException implements Exception {
  ApiException(this.message, {this.statusCode, this.cause});

  final String message;
  final int? statusCode;
  final Object? cause;

  @override
  String toString() => message;
}

bool isNetworkFailure(Object error) {
  if (error is DioException) {
    return error.type == DioExceptionType.connectionError ||
        error.type == DioExceptionType.connectionTimeout ||
        error.type == DioExceptionType.receiveTimeout ||
        error.type == DioExceptionType.sendTimeout;
  }
  return false;
}

Map<String, dynamic> unwrapData(Map<String, dynamic> envelope) {
  final data = envelope['data'];
  if (data is Map<String, dynamic>) {
    return data;
  }
  throw ApiException('Unexpected API response shape.');
}

List<Map<String, dynamic>> unwrapList(Map<String, dynamic> envelope) {
  final data = envelope['data'];
  if (data is List) {
    return data.whereType<Map<String, dynamic>>().toList();
  }
  throw ApiException('Unexpected API list response shape.');
}
