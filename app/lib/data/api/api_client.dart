import 'package:dio/dio.dart';
import '../../app/api_config.dart';

/// One shared HTTP client for every real repository.
class ApiClient {
  ApiClient()
      : dio = Dio(BaseOptions(
          baseUrl: ApiConfig.baseUrl,
          connectTimeout: const Duration(seconds: 8),
          receiveTimeout: const Duration(seconds: 20),
          headers: {'Content-Type': 'application/json'},
        )) {
    dio.interceptors.add(InterceptorsWrapper(
      onRequest: (options, handler) {
        final t = token;
        if (t != null) options.headers['Authorization'] = 'Bearer $t';
        handler.next(options);
      },
      onError: (error, handler) {
        // The server rejected our saved login (it expired). A wrong password at sign-in is not that.
        final expired = error.response?.statusCode == 401 &&
            token != null &&
            !error.requestOptions.path.endsWith('/auth/login');
        if (expired) {
          token = null;
          onUnauthorized?.call();
        }
        handler.next(error);
      },
    ));
  }

  final Dio dio;

  /// Set after login, cleared on logout.
  String? token;

  /// Called when the saved login has expired, so the app can go back to sign-in.
  void Function()? onUnauthorized;

  /// A message a person can read, whatever went wrong.
  static String messageFor(Object error) {
    if (error is DioException) {
      switch (error.type) {
        case DioExceptionType.connectionTimeout:
        case DioExceptionType.sendTimeout:
        case DioExceptionType.receiveTimeout:
        case DioExceptionType.connectionError:
          return 'Server unreachable. Please check your network connection.';
        default:
          break;
      }
      final data = error.response?.data;
      if (data is Map && data['detail'] is String) {
        return data['detail'] as String;
      }
      if (data is Map && data['detail'] is List && (data['detail'] as List).isNotEmpty) {
        return 'Please check what you entered and try again.';
      }
      final code = error.response?.statusCode;
      if (code == 401) return 'Your session expired. Please sign in again.';
      if (code == 403) return 'You do not have permission to do that.';
      if (code == 404) return 'Not found.';
      if (code != null && code >= 500) return 'The server had a problem. Try again in a moment.';
    }
    return 'Something went wrong. Check your connection and try again.';
  }
}