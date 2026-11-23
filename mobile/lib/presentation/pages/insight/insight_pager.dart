import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/di/locator.dart';
import '../../../cubits/insight/insight_args.dart';
import '../../../cubits/insight/insight_cubit.dart';
import '../../../cubits/insight/insight_result_cubit.dart';
import 'insight_page.dart';

/// Insight pages wrapped with their cubits (feature-local Pager).
class InsightPager {
  const InsightPager._();

  static Widget insight(InsightArgs args) => MultiBlocProvider(
    providers: [
      BlocProvider<InsightCubit>(
        create: (_) => locator<InsightCubit>(param1: args),
      ),
      BlocProvider<InsightResultCubit>(
        create: (_) => locator<InsightResultCubit>(param1: args),
      ),
    ],
    child: const InsightPage(),
  );
}
