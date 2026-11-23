import 'package:flutter_bloc/flutter_bloc.dart';

/// UI-only selection state (period tab, category chip, chart tab, angel
/// number…).
class SelectionCubit<T> extends Cubit<T> {
  SelectionCubit(super.initial);

  void select(T value) {
    if (value != state) emit(value);
  }
}
