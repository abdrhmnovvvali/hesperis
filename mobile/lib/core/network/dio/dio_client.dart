import 'package:dio/dio.dart';

import '../../constants/endpoints.dart';
import '../../controllers/session_controller.dart';
import '../../extensions/int_extensions.dart';
import '../../helpers/configs.dart';
import '../../helpers/logger.dart';
import 'base_interceptor.dart';
import 'dio_configs.dart';

part 'token_interceptor.dart';

/// Builds the single [Dio] instance registered in the locator.
class DioClient {
  const DioClient._();

  static Dio create() {
    final dio = Dio(
      BaseOptions(
        baseUrl: Endpoints.baseUrl,
        connectTimeout: DioConfigs.timeout,
        receiveTimeout: DioConfigs.timeout,
        headers: DioConfigs.headers,
      ),
    );

    dio.interceptors.addAll([
      BaseInterceptor(),
      _TokenInterceptor(dio),
      if (Configs.enableLogging)
        LogInterceptor(
          requestBody: true,
          responseBody: true,
          logPrint: (o) => log.debug('$o'),
        ),
    ]);

    return dio;
  }
}
