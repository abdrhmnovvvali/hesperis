import 'package:flutter_bloc/flutter_bloc.dart';

import '../../helpers/app_bloc_observer.dart';
import '../initializer.dart';

class BlocObserverInitializer implements Initializer {
  const BlocObserverInitializer();

  @override
  Future<void> initialize() async => Bloc.observer = AppBlocObserver();
}
