import 'package:dio/dio.dart';
import 'package:lovesync_mobile/core/constants/api_constants.dart';
import 'package:lovesync_mobile/core/storage/auth_storage.dart';

class DioClient {
  final Dio dio;
  final AuthStorage authStorage;
  final Future<void> Function()? onUnauthorized;
  final Future<void> Function({
    required String accessToken,
    required String refreshToken,
  })?
  onTokenRefreshed;
  bool _isHandlingUnauthorized = false;
  Future<_RefreshResult>? _refreshTokenFuture;

  DioClient(
    this.authStorage, {
    this.onUnauthorized,
    this.onTokenRefreshed,
    Dio? dio,
  }) : dio =
           dio ??
           Dio(
             BaseOptions(
               baseUrl: ApiConstants.baseUrl,
               connectTimeout: const Duration(seconds: 10),
               receiveTimeout: const Duration(seconds: 10),
             ),
           ) {
    this.dio.interceptors.add(
      InterceptorsWrapper(
        onRequest: (options, handler) async {
          if (_isAuthPath(options.path)) {
            return handler.next(options);
          }

          final token = await authStorage.readAccessToken();

          if (token != null && token.isNotEmpty) {
            options.headers['Authorization'] = 'Bearer $token';
            options.extra['accessTokenUsed'] = token;
          }

          return handler.next(options);
        },
        onError: (error, handler) async {
          final isUnauthorized = error.response?.statusCode == 401;
          final isRefreshRequest = _isRefreshPath(error.requestOptions.path);
          final isAuthRequest = _isAuthPath(error.requestOptions.path);
          final shouldTryRefresh =
              isUnauthorized &&
              !isAuthRequest &&
              !isRefreshRequest &&
              error.requestOptions.extra['retriedAfterRefresh'] != true;

          if (shouldTryRefresh && await _retryWithLatestToken(error, handler)) {
            return;
          }

          if (shouldTryRefresh) {
            final refreshResult = await _refreshToken();
            if (refreshResult.tokenPair != null) {
              final requestOptions = error.requestOptions;
              requestOptions.extra['retriedAfterRefresh'] = true;
              requestOptions.headers['Authorization'] =
                  'Bearer ${refreshResult.tokenPair!.accessToken}';
              try {
                final response = await this.dio.fetch<dynamic>(requestOptions);
                return handler.resolve(response);
              } on DioException catch (retryError) {
                if (retryError.response?.statusCode != 401) {
                  return handler.next(retryError);
                }
              }
            } else if (refreshResult.isTransientError) {
              // Giữ nguyên phiên đăng nhập khi refresh gặp lỗi mạng/5xx tạm thời.
              return handler.next(error);
            }
          }

          if (isUnauthorized && !isAuthRequest) {
            await _handleUnauthorizedOnce();
          }

          return handler.next(error);
        },
      ),
    );
  }

  Future<bool> _retryWithLatestToken(
    DioException error,
    ErrorInterceptorHandler handler,
  ) async {
    final tokenUsed = error.requestOptions.extra['accessTokenUsed']?.toString();
    final latestToken = await authStorage.readAccessToken();
    if (latestToken == null ||
        latestToken.isEmpty ||
        latestToken == tokenUsed) {
      return false;
    }

    final requestOptions = error.requestOptions;
    requestOptions.extra['retriedAfterRefresh'] = true;
    requestOptions.extra['accessTokenUsed'] = latestToken;
    requestOptions.headers['Authorization'] = 'Bearer $latestToken';
    try {
      final response = await dio.fetch<dynamic>(requestOptions);
      handler.resolve(response);
      return true;
    } on DioException catch (retryError) {
      if (retryError.response?.statusCode != 401) {
        handler.next(retryError);
        return true;
      }
      return false;
    }
  }

  Future<_RefreshResult> _refreshToken() async {
    final activeRefresh = _refreshTokenFuture;
    if (activeRefresh != null) return activeRefresh;

    final future = _requestNewTokenPair();
    _refreshTokenFuture = future;
    try {
      return await future;
    } finally {
      _refreshTokenFuture = null;
    }
  }

  Future<_RefreshResult> _requestNewTokenPair() async {
    final refreshToken = await authStorage.readRefreshToken();
    if (refreshToken == null || refreshToken.isEmpty) {
      return const _RefreshResult.unauthenticated();
    }

    try {
      final response = await dio.post<dynamic>(
        '/auth/refresh',
        data: {'refreshToken': refreshToken},
      );
      final root = response.data;
      final data = root is Map ? root['data'] : null;
      if (data is! Map) return const _RefreshResult.unauthenticated();

      final nextAccessToken = data['accessToken']?.toString() ?? '';
      final nextRefreshToken = data['refreshToken']?.toString() ?? '';
      if (nextAccessToken.isEmpty || nextRefreshToken.isEmpty) {
        return const _RefreshResult.unauthenticated();
      }

      await authStorage.saveAccessToken(nextAccessToken);
      await authStorage.saveRefreshToken(nextRefreshToken);
      await onTokenRefreshed?.call(
        accessToken: nextAccessToken,
        refreshToken: nextRefreshToken,
      );

      return _RefreshResult.refreshed(
        _TokenPair(
          accessToken: nextAccessToken,
          refreshToken: nextRefreshToken,
        ),
      );
    } on DioException catch (error) {
      final statusCode = error.response?.statusCode;
      if (statusCode == 401 || statusCode == 403) {
        return const _RefreshResult.unauthenticated();
      }
      return const _RefreshResult.transientError();
    } catch (_) {
      return const _RefreshResult.transientError();
    }
  }

  Future<void> _handleUnauthorizedOnce() async {
    if (_isHandlingUnauthorized) return;
    _isHandlingUnauthorized = true;
    try {
      final callback = onUnauthorized;
      if (callback != null) {
        await callback();
      } else {
        await authStorage.deleteAccessToken();
        await authStorage.deleteRefreshToken();
        await authStorage.deleteUserId();
      }
    } finally {
      _isHandlingUnauthorized = false;
    }
  }

  static bool _isAuthPath(String path) {
    return path == '/auth/login' ||
        path == '/auth/google' ||
        path == '/auth/register' ||
        path == '/auth/refresh' ||
        path == '/auth/password/forgot' ||
        path == '/auth/password/reset';
  }

  static bool _isRefreshPath(String path) {
    return path == '/auth/refresh';
  }
}

class _RefreshResult {
  const _RefreshResult._({
    this.tokenPair,
    this.isTransientError = false,
  });

  const _RefreshResult.refreshed(_TokenPair pair)
    : this._(tokenPair: pair, isTransientError: false);

  const _RefreshResult.unauthenticated()
    : this._(tokenPair: null, isTransientError: false);

  const _RefreshResult.transientError()
    : this._(tokenPair: null, isTransientError: true);

  final _TokenPair? tokenPair;
  final bool isTransientError;
}

class _TokenPair {
  const _TokenPair({required this.accessToken, required this.refreshToken});

  final String accessToken;
  final String refreshToken;
}
