import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';

import '../core/config/app_config.dart';
import '../core/di/injection.dart';

import '../core/localization/locale_cubit.dart';

import '../core/themes/dark_theme.dart';
import '../core/themes/light_theme.dart';
import '../core/themes/theme_cubit.dart';

import '../core/routing/app_router.dart';
import '../core/routing/route_guards.dart';

import '../l10n/app_localizations.dart';

class BoslaApp extends StatefulWidget {
  const BoslaApp({super.key});

  @override
  State<BoslaApp> createState() => _BoslaAppState();
}

class _BoslaAppState extends State<BoslaApp> {
  late final GoRouter _router;

  @override
  void initState() {
    super.initState();

    _router = AppRouter.create(getIt<RouteGuards>());
  }

  @override
  void dispose() {
    _router.dispose();
    super.dispose();
  }

  ThemeData _applyFont(ThemeData theme, Locale locale) {
    final textTheme = locale.languageCode == 'ar'
        ? GoogleFonts.cairoTextTheme(theme.textTheme)
        : GoogleFonts.interTextTheme(theme.textTheme);

    return theme.copyWith(textTheme: textTheme);
  }

  @override
  Widget build(BuildContext context) {
    return MultiBlocProvider(
      providers: [
        BlocProvider<ThemeCubit>(create: (_) => getIt<ThemeCubit>()),

        BlocProvider<LocaleCubit>(create: (_) => getIt<LocaleCubit>()),
      ],

      child: ScreenUtilInit(
        designSize: const Size(390, 844),
        minTextAdapt: true,
        splitScreenMode: true,

        builder: (context, child) {
          return BlocBuilder<ThemeCubit, ThemeMode>(
            builder: (context, themeMode) {
              return BlocBuilder<LocaleCubit, Locale>(
                builder: (context, locale) {
                  return MaterialApp.router(
                    title: AppConfig.appName,

                    debugShowCheckedModeBanner: false,

                    // Navigation
                    routerConfig: _router,

                    // Themes
                    theme: _applyFont(LightTheme.theme, locale),

                    darkTheme: _applyFont(DarkTheme.theme, locale),

                    themeMode: themeMode,

                    // Localization
                    locale: locale,

                    localizationsDelegates:
                        AppLocalizations.localizationsDelegates,

                    supportedLocales: AppLocalizations.supportedLocales,
                  );
                },
              );
            },
          );
        },
      ),
    );
  }
}
