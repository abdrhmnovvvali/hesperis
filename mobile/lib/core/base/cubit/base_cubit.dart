import 'package:dio/dio.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../di/locator.dart';
import '../../helpers/app_sentry.dart';
import '../../helpers/logger.dart';
import '../../network/global_failure.dart';
import '../../services/internet_checker_service.dart';

part 'base_state.dart';

/// Every data-loading cubit extends this. It owns the loading / success /
/// failure / offline flow so feature cubits contain only feature logic:
///
/// ```dart
/// class DailyCardCubit extends BaseCubit<TarotCard> {
///   DailyCardCubit(this._contract);
///   final TarotContract _contract;
///   Future<void> load() => run(_contract.getDailyCard);
/// }
/// ```
abstract class BaseCubit<T> extends Cubit<BaseState<T>> {
  BaseCubit() : super(Initial<T>());

  bool _isBusy = false;

  @protected
  bool get isBusy => _isBusy;

  /// Data of the last [Success], if any.
  T? get data => switch (state) {
    Success<T>(:final data) => data,
    _ => null,
  };

  @protected
  Future<void> run(
    Future<T> Function() process, {
    bool requiresNetwork = true,
    bool showLoading = true,
    Future<void> Function(T data)? onSuccess,
    GlobalFailure? Function(Object error)? failureOf,
  }) async {
    if (_isBusy) return;
    _isBusy = true;
    try {
      if (showLoading) emit(Loading<T>());
      if (requiresNetwork &&
          !await locator<InternetCheckerService>().hasInternetConnection()) {
        emit(NetworkFailure<T>());
        return;
      }
      final result = await process();
      await onSuccess?.call(result);
      if (!isClosed) emit(Success<T>(result));
    } on DioException catch (e, s) {
      final mapped = failureOf?.call(e);
      if (mapped != null) {
        if (!isClosed) emit(Failure<T>(mapped));
        return;
      }
      if (e.type == DioExceptionType.connectionError) {
        if (!isClosed) emit(NetworkFailure<T>());
        return;
      }
      AppSentry.captureError(e, s);
      if (!isClosed) emit(Failure<T>(GlobalFailure.fromDio(e)));
    } catch (e, s) {
      final mapped = failureOf?.call(e);
      if (mapped != null) {
        if (!isClosed) emit(Failure<T>(mapped));
        return;
      }
      log.error('$runtimeType: $e\n$s');
      AppSentry.captureError(e, s);
      if (!isClosed) emit(Failure<T>(const GlobalFailure.server()));
    } finally {
      _isBusy = false;
    }
  }
}
