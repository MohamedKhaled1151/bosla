import 'package:dio/dio.dart';
import 'package:get_it/get_it.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import '../networking/api_client.dart';
import '../networking/dio_factory.dart';

import '../storage/preferences_service.dart';
import '../storage/secure_storage_service.dart';

import '../localization/locale_cubit.dart';
import '../themes/theme_cubit.dart';

import '../routing/route_guards.dart';

Future<void> registerCoreDependencies(GetIt getIt) async {
  // Shared Preferences
  final preferences = await SharedPreferences.getInstance();

  getIt.registerSingleton<SharedPreferences>(
    preferences,
  );

  // Secure Storage
  getIt.registerLazySingleton<FlutterSecureStorage>(
        () => const FlutterSecureStorage(),
  );

  // Preferences Service
  getIt.registerLazySingleton<PreferencesService>(
        () => PreferencesService(
      getIt<SharedPreferences>(),
    ),
  );

  // Secure Storage Service
  getIt.registerLazySingleton<SecureStorageService>(
        () => SecureStorageService(
      getIt<FlutterSecureStorage>(),
    ),
  );

  // Dio
  getIt.registerLazySingleton<Dio>(
        () => DioFactory.create(
      getIt<SecureStorageService>(),
    ),
  );

  // Public Dio
  getIt.registerLazySingleton<Dio>(
        () => DioFactory.createPublicClient(),
    instanceName: 'publicDio',
  );

  // API Client
  getIt.registerLazySingleton<ApiClient>(
        () => ApiClient(
      getIt<Dio>(),
    ),
  );

  // Theme Cubit
  getIt.registerFactory<ThemeCubit>(
        () => ThemeCubit(
      getIt<PreferencesService>(),
    ),
  );

  // Locale Cubit
  getIt.registerFactory<LocaleCubit>(
        () => LocaleCubit(
      getIt<PreferencesService>(),
    ),
  );

  // Route Guards
  getIt.registerLazySingleton<RouteGuards>(
        () => RouteGuards(),
  );
}