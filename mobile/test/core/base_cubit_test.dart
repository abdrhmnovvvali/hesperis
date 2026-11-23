import 'package:hesperis/core/base/cubit/base_cubit.dart';
import 'package:hesperis/core/constants/locale_keys.dart';
import 'package:hesperis/core/di/locator.dart';
import 'package:hesperis/core/services/internet_checker_service.dart';
import 'package:flutter_test/flutter_test.dart';

class _FakeInternet implements InternetCheckerService {
  _FakeInternet(this.online);
  bool online;

  @override
  Future<bool> hasInternetConnection() async => online;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _TestCubit extends BaseCubit<int> {
  Future<void> load(Future<int> Function() process) => run(process);
}

void main() {
  late _FakeInternet internet;

  setUp(() {
    locator.reset();
    internet = _FakeInternet(true);
    locator.registerSingleton<InternetCheckerService>(internet);
  });

  test('emits Loading then Success with data', () async {
    final cubit = _TestCubit();
    final states = <BaseState<int>>[];
    final sub = cubit.stream.listen(states.add);

    await cubit.load(() async => 42);
    await Future<void>.delayed(Duration.zero);

    expect(states, [const Loading<int>(), const Success<int>(42)]);
    expect(cubit.data, 42);
    await sub.cancel();
    await cubit.close();
  });

  test('emits NetworkFailure when offline', () async {
    internet.online = false;
    final cubit = _TestCubit();

    await cubit.load(() async => 1);

    expect(cubit.state, isA<NetworkFailure<int>>());
    await cubit.close();
  });

  test('emits Failure with generic message on unexpected error', () async {
    final cubit = _TestCubit();

    await cubit.load(() async => throw StateError('boom'));

    final state = cubit.state as Failure<int>;
    expect(state.failure.messageKey, LocaleKeys.errorGeneric);
    await cubit.close();
  });
}
