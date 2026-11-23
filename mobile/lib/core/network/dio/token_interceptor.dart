part of 'dio_client.dart';

/// Adds `Authorization: Bearer` and transparently refreshes an expired access
/// token once. Queued, so parallel 401s trigger a single refresh.
class _TokenInterceptor extends QueuedInterceptor {
  _TokenInterceptor(this._dio);

  final Dio _dio;

  /// Separate client so the refresh call doesn't pass through this interceptor.
  late final Dio _refreshDio = Dio(_dio.options);

  @override
  void onRequest(RequestOptions options, RequestInterceptorHandler handler) {
    final token = SessionController.accessToken;
    if (token != null) options.headers['Authorization'] = 'Bearer $token';
    handler.next(options);
  }

  @override
  Future<void> onError(
    DioException err,
    ErrorInterceptorHandler handler,
  ) async {
    final statusCode = err.response?.statusCode;
    final refreshToken = SessionController.refreshToken;
    // Public auth calls (refresh, anonymous, social): a 401 there means a bad
    // credential, not an expired access token.
    final isAuthCall = err.requestOptions.path.startsWith('/auth/');

    if (!statusCode.isUnauthorized || refreshToken == null || isAuthCall) {
      return handler.next(err);
    }

    try {
      final response = await _refreshDio.post(
        Endpoints.authRefresh,
        data: {'refreshToken': refreshToken},
      );
      await SessionController.saveTokens(
        access: response.data['accessToken'] as String,
        refresh: response.data['refreshToken'] as String,
      );

      final retryOptions = err.requestOptions
        ..headers['Authorization'] = 'Bearer ${SessionController.accessToken}';
      handler.resolve(await _dio.fetch(retryOptions));
    } on DioException catch (e) {
      log.warning('Token refresh failed: ${e.response?.statusCode}');
      await SessionController.clear();
      handler.next(err);
    }
  }
}
