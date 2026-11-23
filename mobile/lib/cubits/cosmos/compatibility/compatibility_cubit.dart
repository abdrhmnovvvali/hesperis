import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/astro/cosmos/compatibility.dart';
import '../../../core/astro/zodiac.dart';

/// Symbolic sign-to-sign compatibility (pure on-device UI state).
class CompatibilityCubit extends Cubit<CompatibilityResult> {
  CompatibilityCubit(ZodiacSign me)
    : super(
        CompatibilityCalculator.compute(
          me,
          // Start on a trine partner: same element, a friendly first view.
          ZodiacSign.values[(me.index + 4) % 12],
          CompatibilityMode.love,
        ),
      );

  void selectPartner(ZodiacSign partner) =>
      emit(CompatibilityCalculator.compute(state.me, partner, state.mode));

  void selectMode(CompatibilityMode mode) =>
      emit(CompatibilityCalculator.compute(state.me, state.partner, mode));
}
