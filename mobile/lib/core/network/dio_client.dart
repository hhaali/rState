import 'dart:async';
import 'package:dio/dio.dart';
import '../../app/env.dart';
import '../../features/auth/data/auth_repository.dart';

String _ensureSlash(String s) => s.endsWith('/') ? s : '$s/';

class DioClient {
  DioClient._();
  static final DioClient instance = DioClient._();

  final Dio _dio = Dio(
    BaseOptions(
      baseUrl: _ensureSlash(Env.baseUrl),
      // Increase timeouts for slower local backend responses during dev
      connectTimeout: const Duration(seconds: 30),
      receiveTimeout: const Duration(seconds: 60),
      headers: {'Accept': 'application/json'},
    ),
  );

  Dio get dio {
    // Add interceptors once
    if (!_dio.interceptors.any((i) => i is _AuthInterceptor)) {
      _dio.interceptors.add(_AuthInterceptor());
    }
    if (!_dio.interceptors.any((i) => i is LogInterceptor)) {
      _dio.interceptors.add(LogInterceptor(
        request: true,
        requestHeader: true,
        requestBody: true,
        responseHeader: false,
        responseBody: true,
        error: true,
      ));
    }
    return _dio;
  }
}

/// Adds Authorization header and refreshes on 401 (once), then retries.
class _AuthInterceptor extends Interceptor {
  Future<String?>? _refreshing;

  @override
  Future<void> onRequest(
      RequestOptions options, RequestInterceptorHandler handler) async {
    // Auth
    final tok = await AuthRepository.instance.readAccessToken();
    if (tok != null && tok.isNotEmpty) {
      options.headers['Authorization'] = 'Bearer $tok';
    }

    // 🔤 Localization (pick a real source of truth for the language)
    final lang = 'en'; // or read from your settings / app state
    options.headers['Accept-Language'] = lang;

    // Add ?lang=... without clobbering existing params
    final qp = Map<String, dynamic>.from(options.queryParameters);
    qp.putIfAbsent('lang', () => lang);
    options.queryParameters = qp;

    handler.next(options);
  }

  @override
  Future<void> onError(
      DioException err, ErrorInterceptorHandler handler) async {
    final res = err.response;
    final req = err.requestOptions;

    // Only handle first 401 for non-refresh calls
    final is401 = res?.statusCode == 401;
    final alreadyRetried = req.extra['__ret'] == true;
    final isRefreshCall = req.path.endsWith('/auth/token/refresh/');

    if (is401 && !alreadyRetried && !isRefreshCall) {
      try {
        _refreshing ??= AuthRepository.instance.refresh();
        final newAccess = await _refreshing;
        _refreshing = null;

        if (newAccess == null || newAccess.isEmpty) {
          return handler.next(err);
        }

        // retry
        final headers = Map<String, dynamic>.from(req.headers);
        headers['Authorization'] = 'Bearer $newAccess';

        final newReq = Options(
          method: req.method,
          headers: headers,
          responseType: req.responseType,
          contentType: req.contentType,
          followRedirects: req.followRedirects,
          receiveDataWhenStatusError: req.receiveDataWhenStatusError,
          validateStatus: req.validateStatus,
        );

        req.extra['__ret'] = true;

        final dio = DioClient.instance.dio;
        final retried = await dio.request<dynamic>(
          req.path,
          data: req.data,
          queryParameters: req.queryParameters,
          options: newReq,
        );
        return handler.resolve(retried);
      } catch (_) {
        _refreshing = null;
        return handler.next(err);
      }
    }

    handler.next(err);
  }
}
