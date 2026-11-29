import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class AuthInterceptor extends Interceptor {
  @override
  Future<void> onRequest(
    RequestOptions options,
    RequestInterceptorHandler handler,
  ) async {
    var session = Supabase.instance.client.auth.currentSession;

    // Auto-refresh expired session if a user is logged in
    if (session != null && session.isExpired) {
      debugPrint('[AuthInterceptor] Session is expired. Attempting refresh...');
      try {
        final response = await Supabase.instance.client.auth.refreshSession();
        session = response.session;
      } catch (e) {
        debugPrint('[AuthInterceptor] Session refresh failed: $e');
      }
    }

    if (session != null) {
      final token = session.accessToken;
      debugPrint('[AuthInterceptor] token: $token');
      options.headers['Authorization'] = 'Bearer $token';
      debugPrint('[AuthInterceptor] Authorization header added.');
    } else {
      debugPrint('[AuthInterceptor] WARNING: No active session found.');
    }

    super.onRequest(options, handler);
  }

  @override
  Future<void> onError(
    DioException err,
    ErrorInterceptorHandler handler,
  ) async {
    final statusCode = err.response?.statusCode;
    final alreadyRetried = err.requestOptions.extra['_authRetried'] == true;

    if ((statusCode == 401 || statusCode == 403) && !alreadyRetried) {
      debugPrint(
        '[AuthInterceptor] Received $statusCode on ${err.requestOptions.path}. Attempting session refresh...',
      );
      try {
        final refreshRes = await Supabase.instance.client.auth.refreshSession();
        final newSession = refreshRes.session;
        if (newSession != null) {
          final opts = err.requestOptions;
          opts.extra['_authRetried'] = true;
          opts.headers['Authorization'] = 'Bearer ${newSession.accessToken}';

          final retryDio = Dio(
            BaseOptions(
              baseUrl: opts.baseUrl,
              connectTimeout: opts.connectTimeout,
              receiveTimeout: opts.receiveTimeout,
              sendTimeout: opts.sendTimeout,
            ),
          );
          final response = await retryDio.fetch(opts);
          return handler.resolve(response);
        }
      } catch (e) {
        debugPrint('[AuthInterceptor] Session refresh on $statusCode failed: $e');
      }
    }

    super.onError(err, handler);
  }
}
