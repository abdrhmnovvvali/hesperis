part of 'base_cubit.dart';

@immutable
sealed class BaseState<T> extends Equatable {
  const BaseState();

  @override
  List<Object?> get props => [];
}

final class Initial<T> extends BaseState<T> {
  const Initial();
}

final class Loading<T> extends BaseState<T> {
  const Loading();
}

final class Success<T> extends BaseState<T> {
  const Success(this.data);

  final T data;

  @override
  List<Object?> get props => [data];
}

final class Failure<T> extends BaseState<T> {
  const Failure(this.failure);

  final GlobalFailure failure;

  @override
  List<Object?> get props => [failure];
}

final class NetworkFailure<T> extends BaseState<T> {
  const NetworkFailure();

  GlobalFailure get failure => const GlobalFailure.network();
}
