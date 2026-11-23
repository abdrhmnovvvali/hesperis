import 'package:dio/dio.dart';
import 'package:equatable/equatable.dart';

import '../constants/locale_keys.dart';

/// UI-facing error. [messageKey] is a [LocaleKeys] value; [message] is a
/// server-provided, already-localized text (the backend reads Accept-Language).
class GlobalFailure extends Equatable {
  const GlobalFailure({
    this.message,
    this.messageKey = LocaleKeys.errorGeneric,
  });

  const GlobalFailure.server()
    : message = null,
      messageKey = LocaleKeys.errorGeneric;
  const GlobalFailure.network()
    : message = null,
      messageKey = LocaleKeys.errorNetwork;

  /// NestJS error body: `{ "statusCode": 400, "message": "..." | [...] }`.
  factory GlobalFailure.fromDio(DioException e) {
    final data = e.response?.data;
    if (data is Map && data['message'] != null) {
      final msg = data['message'];
      return GlobalFailure(message: msg is List ? msg.join('\n') : '$msg');
    }
    return const GlobalFailure.server();
  }

  final String? message;
  final String messageKey;

  @override
  List<Object?> get props => [message, messageKey];
}
