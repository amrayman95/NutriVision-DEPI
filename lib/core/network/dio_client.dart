import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';

/// Shared Dio client factory with Auth Token, Logging, and Error Mapping
/// interceptors (Module 1 Core Architecture).
class DioClient {
  DioClient({
    String? baseUrl,
    String? Function()? authTokenProvider,
    bool enableLogging = kDebugMode,
  }) : dio = Dio(
          BaseOptions(
            baseUrl: baseUrl ?? '',
            connectTimeout: const Duration(seconds: 20),
            receiveTimeout: const Duration(seconds: 45),
            sendTimeout: const Duration(seconds: 30),
            headers: const {
              'Accept': 'application/json',
              'User-Agent': 'NutriVision-DEPI/1.0 (Flutter)',
            },
          ),
        ) {
    dio.interceptors.addAll([
      _AuthTokenInterceptor(authTokenProvider),
      if (enableLogging) _LoggingInterceptor(),
      _ErrorMappingInterceptor(),
    ]);
  }

  final Dio dio;
}

class _AuthTokenInterceptor extends Interceptor {
  _AuthTokenInterceptor(this._tokenProvider);

  final String? Function()? _tokenProvider;

  @override
  void onRequest(RequestOptions options, RequestInterceptorHandler handler) {
    final token = _tokenProvider?.call();
    if (token != null && token.isNotEmpty) {
      options.headers.putIfAbsent('Authorization', () => 'Bearer $token');
    }
    handler.next(options);
  }
}

class _LoggingInterceptor extends Interceptor {
  @override
  void onRequest(RequestOptions options, RequestInterceptorHandler handler) {
    debugPrint('[DIO ->] ${options.method} ${options.uri}');
    handler.next(options);
  }

  @override
  void onResponse(
    Response<dynamic> response,
    ResponseInterceptorHandler handler,
  ) {
    debugPrint('[DIO <-] ${response.statusCode} ${response.requestOptions.uri}');
    handler.next(response);
  }

  @override
  void onError(DioException err, ErrorInterceptorHandler handler) {
    debugPrint('[DIO !!] ${err.type} ${err.message}');
    handler.next(err);
  }
}

class _ErrorMappingInterceptor extends Interceptor {
  @override
  void onError(DioException err, ErrorInterceptorHandler handler) {
    handler.next(err);
  }
}
