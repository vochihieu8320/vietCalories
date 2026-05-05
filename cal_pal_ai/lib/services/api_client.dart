import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'api_config.dart';

/// Provides a Dio HTTP client with an interceptor that attaches the current
/// Supabase access token on every request. Reads the token freshly per call
/// — never cache, since supabase_flutter rotates tokens in the background.
final apiClientProvider = Provider<Dio>((ref) {
  final dio = Dio(BaseOptions(
    baseUrl: apiBaseUrl,
    // Generous timeouts. Dev backend hits Supabase over the wire (Tokyo region
    // from Vietnam), so a small write that touches a few columns can easily
    // take 3–4s on a warm connection and longer on cold connect / slow wifi.
    // Aggressive 10s timeouts were silently killing onboarding saves.
    connectTimeout: const Duration(seconds: 30),
    receiveTimeout: const Duration(seconds: 30),
    sendTimeout: const Duration(seconds: 30),
    headers: {'Accept': 'application/json'},
  ));
  dio.interceptors.add(InterceptorsWrapper(
    onRequest: (options, handler) async {
      final auth = Supabase.instance.client.auth;
      var session = auth.currentSession;
      // Refresh proactively if the cached token is expired or about to expire
      // (within 30s). Supabase issues access tokens with ~1h TTL.
      if (session != null && session.isExpired) {
        try {
          final res = await auth.refreshSession();
          session = res.session ?? session;
          // ignore: avoid_print
          print('[API] refreshed expired session');
        } catch (e) {
          // ignore: avoid_print
          print('[API] refresh failed: $e — sending stale token, server will 401');
        }
      }
      final token = session?.accessToken;
      if (token != null) {
        options.headers['Authorization'] = 'Bearer $token';
      }
      handler.next(options);
    },
    onError: (err, handler) async {
      // Defensive: if a request still came back 401, try one auto-refresh + retry.
      if (err.response?.statusCode == 401 &&
          err.requestOptions.extra['retried'] != true) {
        try {
          final res = await Supabase.instance.client.auth.refreshSession();
          final token = res.session?.accessToken;
          if (token != null) {
            err.requestOptions.headers['Authorization'] = 'Bearer $token';
            err.requestOptions.extra['retried'] = true;
            final retryDio = Dio(BaseOptions(baseUrl: apiBaseUrl));
            final response = await retryDio.fetch(err.requestOptions);
            return handler.resolve(response);
          }
        } catch (e) {
          // fall through to normal error handling
        }
      }
      handler.next(err);
    },
  ));
  return dio;
});
