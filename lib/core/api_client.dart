import 'dart:typed_data';

import 'package:dio/dio.dart';

class ApiConfig {
  ApiConfig._();

  static const String baseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: 'http://localhost:8000/api',
  );

  static const bool enableRemoteApi = bool.fromEnvironment(
    'ENABLE_REMOTE_API',
    defaultValue: true,
  );

  static const bool requireAuthOnStart = bool.fromEnvironment(
    'REQUIRE_AUTH_ON_START',
    defaultValue: false,
  );
}

class ApiException implements Exception {
  const ApiException({
    required this.message,
    this.statusCode,
    this.fieldErrors,
  });

  final String message;
  final int? statusCode;
  final Map<String, String>? fieldErrors;

  @override
  String toString() => 'ApiException($statusCode): $message';
}

class ApiClient {
  ApiClient({String? baseUrl})
      : _dio = Dio(
          BaseOptions(
            baseUrl: baseUrl ?? ApiConfig.baseUrl,
            connectTimeout: const Duration(seconds: 10),
            receiveTimeout: const Duration(seconds: 15),
            headers: const {'Content-Type': 'application/json'},
          ),
        ) {
    _dio.interceptors.add(
      InterceptorsWrapper(
        onRequest: (options, handler) {
          final skipAuth = options.extra['skipAuth'] == true;
          final token = _accessToken;
          if (!skipAuth && token != null && token.isNotEmpty) {
            options.headers['Authorization'] = 'Bearer $token';
          }
          handler.next(options);
        },
        onError: (err, handler) async {
          final status = err.response?.statusCode;
          final options = err.requestOptions;
          final alreadyRetried = options.extra['_retried'] == true;
          final isAuthEndpoint = options.path.contains('/auth/login/') ||
              options.path.contains('/auth/signup/') ||
              options.path.contains('/auth/refresh/');

          if (status == 401 &&
              !alreadyRetried &&
              !isAuthEndpoint &&
              _refreshToken != null &&
              _refreshToken!.isNotEmpty) {
            final refreshed = await _tryRefreshToken();
            if (refreshed) {
              options.extra['_retried'] = true;
              options.headers['Authorization'] = 'Bearer $_accessToken';
              try {
                final retryResponse = await _dio.fetch<dynamic>(options);
                return handler.resolve(retryResponse);
              } on DioException catch (retryErr) {
                return handler.next(retryErr);
              }
            }
          }
          handler.next(err);
        },
      ),
    );
  }

  final Dio _dio;
  String? _accessToken;
  String? _refreshToken;
  Future<bool>? _refreshFuture;

  String? get accessToken => _accessToken;
  String? get refreshToken => _refreshToken;

  void setAccessToken(String? token) {
    _accessToken = token;
  }

  void setTokens({String? accessToken, String? refreshToken}) {
    _accessToken = accessToken;
    if (refreshToken != null) {
      _refreshToken = refreshToken;
    }
  }

  void clearTokens() {
    _accessToken = null;
    _refreshToken = null;
  }

  Future<bool> _tryRefreshToken() async {
    if (_refreshFuture != null) {
      return _refreshFuture!;
    }
    _refreshFuture = () async {
      try {
        final refreshDio = Dio(
          BaseOptions(
            baseUrl: _dio.options.baseUrl,
            connectTimeout: const Duration(seconds: 10),
            receiveTimeout: const Duration(seconds: 15),
            headers: const {'Content-Type': 'application/json'},
          ),
        );
        final res = await refreshDio.post<Map<String, dynamic>>(
          '/auth/refresh/',
          data: {'refresh': _refreshToken},
        );
        final newAccess = res.data?['access']?.toString();
        final newRefresh = res.data?['refresh']?.toString();
        if (newAccess != null && newAccess.isNotEmpty) {
          _accessToken = newAccess;
          if (newRefresh != null && newRefresh.isNotEmpty) {
            _refreshToken = newRefresh;
          }
          return true;
        }
        clearTokens();
        return false;
      } catch (_) {
        clearTokens();
        return false;
      } finally {
        _refreshFuture = null;
      }
    }();
    return _refreshFuture!;
  }

  Future<Response<T>> get<T>(
    String path, {
    Map<String, dynamic>? queryParameters,
    bool skipAuth = false,
  }) async {
    try {
      return await _dio.get<T>(
        path,
        queryParameters: queryParameters,
        options: Options(extra: {'skipAuth': skipAuth}),
      );
    } on DioException catch (e) {
      throw _mapError(e);
    }
  }

  Future<Response<T>> post<T>(
    String path, {
    Object? data,
    bool skipAuth = false,
  }) async {
    try {
      return await _dio.post<T>(
        path,
        data: data,
        options: Options(extra: {'skipAuth': skipAuth}),
      );
    } on DioException catch (e) {
      throw _mapError(e);
    }
  }

  Future<Response<T>> patch<T>(
    String path, {
    Object? data,
    bool skipAuth = false,
  }) async {
    try {
      return await _dio.patch<T>(
        path,
        data: data,
        options: Options(extra: {'skipAuth': skipAuth}),
      );
    } on DioException catch (e) {
      throw _mapError(e);
    }
  }

  Future<Response<T>> delete<T>(
    String path, {
    bool skipAuth = false,
  }) async {
    try {
      return await _dio.delete<T>(
        path,
        options: Options(extra: {'skipAuth': skipAuth}),
      );
    } on DioException catch (e) {
      throw _mapError(e);
    }
  }

  Future<Response<T>> postMultipart<T>(
    String path, {
    required Uint8List bytes,
    required String filename,
    String fieldName = 'file',
    bool skipAuth = false,
  }) async {
    try {
      final formData = FormData.fromMap({
        fieldName: MultipartFile.fromBytes(bytes, filename: filename),
      });
      return await _dio.post<T>(
        path,
        data: formData,
        options: Options(
          contentType: 'multipart/form-data',
          receiveTimeout: const Duration(seconds: 30),
          extra: {'skipAuth': skipAuth},
        ),
      );
    } on DioException catch (e) {
      throw _mapError(e);
    }
  }

  ApiException _mapError(DioException e) {
    final status = e.response?.statusCode;
    final data = e.response?.data;
    String msg = e.message ?? '네트워크 요청에 실패했습니다.';
    Map<String, String>? fieldErrors;

    if (status == 429) {
      final retryAfter = e.response?.headers.value('retry-after');
      final seconds = retryAfter != null ? int.tryParse(retryAfter.trim()) : null;
      msg = seconds != null && seconds > 0
          ? '요청이 너무 많습니다. 약 $seconds초 후 다시 시도해 주세요.'
          : '요청이 너무 많습니다. 잠시 후 다시 시도해 주세요.';
      return ApiException(message: msg, statusCode: status);
    }

    if (data is Map<String, dynamic>) {
      if (data['detail'] != null) {
        msg = data['detail'].toString();
      } else if (data['non_field_errors'] is List &&
          (data['non_field_errors'] as List).isNotEmpty) {
        msg = (data['non_field_errors'] as List).first.toString();
      } else {
        final extracted = <String, String>{};
        data.forEach((key, value) {
          if (value is List && value.isNotEmpty) {
            extracted[key] = value.first.toString();
          } else if (value != null) {
            extracted[key] = value.toString();
          }
        });
        if (extracted.isNotEmpty) {
          fieldErrors = extracted;
          msg = extracted.values.first;
        }
      }
    } else if (data is String && data.isNotEmpty) {
      msg = data;
    }

    return ApiException(
      message: msg,
      statusCode: status,
      fieldErrors: fieldErrors,
    );
  }
}
