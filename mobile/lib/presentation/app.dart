import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import '../core/constants/app_themes.dart';
import '../core/di/locator.dart';
import '../core/helpers/app_global_keys.dart';
import '../core/helpers/app_localizations.dart';
import '../core/helpers/configs.dart';
import '../cubits/app/connectivity/connectivity_cubit.dart';
import '../cubits/app/language/language_cubit.dart';
import '../router/app_router.dart';

class HesperisApp extends StatelessWidget {
  const HesperisApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiBlocProvider(
      providers: [
        BlocProvider<LanguageCubit>(create: (_) => locator()),
        BlocProvider<ConnectivityCubit>(create: (_) => locator()),
      ],
      child: ScreenUtilInit(
        designSize: Configs.designSize,
        minTextAdapt: true,
        builder: (_, _) => BlocBuilder<LanguageCubit, Locale>(
          builder: (_, locale) => MaterialApp.router(
            title: Configs.appName,
            debugShowCheckedModeBanner: false,
            locale: locale,
            supportedLocales: AppLocalizations.supportedLocales,
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            theme: AppThemes.dark,
            themeMode: ThemeMode.dark,
            routerConfig: appRouter,
            scaffoldMessengerKey: AppGlobalKeys().scaffoldMessengerKey,
          ),
        ),
      ),
    );
  }
}
