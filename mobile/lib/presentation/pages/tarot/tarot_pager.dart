import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/di/locator.dart';
import '../../../cubits/tarot/deep/deep_reading_cubit.dart';
import '../../../cubits/tarot/deep/tarot_reading_cubit.dart';
import '../../../cubits/tarot/home/tarot_home_cubit.dart';
import '../../../cubits/tarot/library/tarot_library_cubit.dart';
import '../../../cubits/tarot/reveal/card_reveal_cubit.dart';
import '../../../cubits/tarot/spread/spread_draw_cubit.dart';
import '../../../cubits/tarot/spread/spread_models.dart';
import '../../../cubits/tarot/spread/spread_result_cubit.dart';
import '../../../cubits/tarot/yes_no/yes_no_cubit.dart';
import 'card_reveal/card_reveal_page.dart';
import 'deep/deep_reading_page.dart';
import 'library/card_library_page.dart';
import 'spread/spread_draw_page.dart';
import 'spread/spread_result_page.dart';
import 'tarot_page.dart';
import 'yes_no/yes_no_page.dart';

/// Tarot pages wrapped with their cubits (feature-local Pager).
class TarotPager {
  const TarotPager._();

  static Widget get home => BlocProvider<TarotHomeCubit>(
    create: (_) => locator<TarotHomeCubit>()..load(),
    child: const TarotPage(),
  );

  static Widget get daily => BlocProvider<CardRevealCubit>(
    create: (_) => locator<CardRevealCubit>()..loadDaily(),
    child: const CardRevealPage(),
  );

  static Widget card(String id) => BlocProvider<CardRevealCubit>(
    create: (_) => locator<CardRevealCubit>()..loadCard(id),
    child: const CardRevealPage(),
  );

  static Widget spread(SpreadType type) => BlocProvider<SpreadDrawCubit>(
    create: (_) => locator<SpreadDrawCubit>(param1: type),
    child: const SpreadDrawPage(),
  );

  static Widget spreadResult(SpreadReading reading) => MultiBlocProvider(
    providers: [
      BlocProvider<SpreadResultCubit>(
        create: (_) => locator<SpreadResultCubit>(param1: reading),
      ),
      BlocProvider<TarotReadingCubit>(
        create: (_) => locator<TarotReadingCubit>(param1: reading)..load(),
      ),
    ],
    child: const SpreadResultPage(),
  );

  static Widget deepReading(DeepReadingArgs args) =>
      BlocProvider<DeepReadingCubit>(
        create: (_) => locator<DeepReadingCubit>(param1: args)..load(),
        child: const DeepReadingPage(),
      );

  static Widget get yesNo => BlocProvider<YesNoCubit>(
    create: (_) => locator<YesNoCubit>(),
    child: const YesNoPage(),
  );

  static Widget get library => MultiBlocProvider(
    providers: [
      BlocProvider<TarotLibraryCubit>(
        create: (_) => locator<TarotLibraryCubit>()..load(),
      ),
      BlocProvider<LibraryFilterCubit>(
        create: (_) => locator<LibraryFilterCubit>(),
      ),
    ],
    child: const CardLibraryPage(),
  );
}
