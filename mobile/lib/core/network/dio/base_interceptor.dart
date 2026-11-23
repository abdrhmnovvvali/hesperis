import 'package:dio/dio.dart';

import '../../controllers/settings_controller.dart';

/// Sends the user's language so the backend returns localized content.
class BaseInterceptor extends Interceptor {
  @override
  void onRequest(RequestOptions options, RequestInterceptorHandler handler) {
    options.headers['Accept-Language'] = SettingsController.language;
    handler.next(options);
  }
}
