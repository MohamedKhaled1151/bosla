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

import '../services/auth_session_service.dart';

import '../data/datasources/remote/auth/auth_api_service.dart';
import '../data/repositories/auth/auth_repository.dart';

import '../../features/splash/logic/splash_cubit.dart';
import '../../features/onboarding/logic/onboarding_cubit.dart';

import '../../features/auth/logic/login/login_cubit.dart';
import '../../features/auth/logic/register/register_cubit.dart';
import '../../features/auth/logic/otp/otp_cubit.dart';

import '../../features/auth/logic/forgot_password/forgot_password_cubit.dart';

import '../../features/auth/logic/reset_password/reset_password_cubit.dart';
import '../data/datasources/remote/user/user_api_service.dart';
import '../data/repositories/user/user_repository.dart';

import '../../features/initial_setup/logic/initial_setup_cubit.dart';
import '../data/datasources/remote/activity/activity_api_service.dart';
import '../data/datasources/remote/category/category_api_service.dart';
import '../data/datasources/remote/dashboard/dashboard_api_service.dart';

import '../data/repositories/activity/activity_repository.dart';
import '../data/repositories/category/category_repository.dart';
import '../data/repositories/dashboard/dashboard_repository.dart';

import '../../features/activities/logic/activities_cubit.dart';
import '../../features/categories/logic/categories_cubit.dart';
import '../../features/dashboard/logic/dashboard_cubit.dart';
import '../data/datasources/remote/focus/focus_api_service.dart';

import '../data/repositories/focus/focus_repository.dart';

import '../../features/focus/logic/focus_cubit.dart';
import '../data/datasources/remote/task/task_api_service.dart';
import '../data/datasources/remote/goal/goal_api_service.dart';

import '../data/repositories/task/task_repository.dart';
import '../data/repositories/goal/goal_repository.dart';

import '../../features/tasks/logic/tasks_cubit.dart';

import '../data/datasources/remote/planner/planner_api_service.dart';
import '../data/repositories/planner/planner_repository.dart';

import '../data/datasources/remote/ai/ai_api_service.dart';
import '../data/repositories/ai/ai_repository.dart';

import '../../features/planner/logic/planner_cubit.dart';
import '../data/datasources/remote/settings/settings_api_service.dart';
import '../data/repositories/settings/settings_repository.dart';

import '../../features/settings/logic/settings_cubit.dart';
import '../../features/notifications/logic/notifications_cubit.dart';
import '../../features/analytics/logic/analytics_cubit.dart';
import '../../features/ai/logic/ai_insights_cubit.dart';

Future<void> registerCoreDependencies(GetIt getIt) async {
  // Shared Preferences

  final preferences = await SharedPreferences.getInstance();

  getIt.registerSingleton<SharedPreferences>(preferences);

  // Secure Storage

  getIt.registerLazySingleton<FlutterSecureStorage>(
    () => const FlutterSecureStorage(),
  );

  // Preferences Service

  getIt.registerLazySingleton<PreferencesService>(
    () => PreferencesService(getIt<SharedPreferences>()),
  );

  // Secure Storage Service

  getIt.registerLazySingleton<SecureStorageService>(
    () => SecureStorageService(getIt<FlutterSecureStorage>()),
  );

  // Route Guards

  getIt.registerLazySingleton<RouteGuards>(() => RouteGuards());

  // Public Dio

  getIt.registerLazySingleton<Dio>(
    () => DioFactory.createPublicClient(),
    instanceName: 'publicDio',
  );

  // Authentication Session

  getIt.registerLazySingleton<AuthSessionService>(
    () => AuthSessionService(
      publicDio: getIt<Dio>(instanceName: 'publicDio'),
      storage: getIt<SecureStorageService>(),
      routeGuards: getIt<RouteGuards>(),
    ),
  );

  // Authenticated Dio

  getIt.registerLazySingleton<Dio>(
    () => DioFactory.create(
      getIt<SecureStorageService>(),
      getIt<AuthSessionService>(),
    ),
  );

  // API Client

  getIt.registerLazySingleton<ApiClient>(() => ApiClient(getIt<Dio>()));

  // Authentication API Service

  getIt.registerLazySingleton<AuthApiService>(
    () => AuthApiService(getIt<Dio>()),
  );

  // Authentication Repository

  getIt.registerLazySingleton<AuthRepository>(
    () => AuthRepository(getIt<AuthApiService>()),
  );

  // Theme Cubit

  getIt.registerFactory<ThemeCubit>(
    () => ThemeCubit(getIt<PreferencesService>()),
  );

  // Locale Cubit

  getIt.registerFactory<LocaleCubit>(
    () => LocaleCubit(getIt<PreferencesService>()),
  );

  // Splash Cubit

  getIt.registerFactory<SplashCubit>(
    () => SplashCubit(
      getIt<PreferencesService>(),
      getIt<RouteGuards>(),
      getIt<AuthSessionService>(),
    ),
  );

  // Onboarding Cubit

  getIt.registerFactory<OnboardingCubit>(
    () => OnboardingCubit(getIt<PreferencesService>()),
  );

  // Login Cubit
  getIt.registerFactory<LoginCubit>(
    () => LoginCubit(getIt<AuthSessionService>()),
  );
  getIt.registerFactory<RegisterCubit>(
    () => RegisterCubit(getIt<AuthRepository>()),
  );

  // Email Verification Cubit
  getIt.registerFactory<OtpCubit>(() => OtpCubit(getIt<AuthRepository>()));

  // Forgot Password Cubit
  getIt.registerFactory<ForgotPasswordCubit>(
    () => ForgotPasswordCubit(getIt<AuthRepository>()),
  );

  // Reset Password Cubit
  getIt.registerFactory<ResetPasswordCubit>(
    () => ResetPasswordCubit(getIt<AuthRepository>()),
  );
  // User API

  getIt.registerLazySingleton<UserApiService>(
    () => UserApiService(getIt<Dio>()),
  );

  // User Repository

  getIt.registerLazySingleton<UserRepository>(
    () => UserRepository(getIt<UserApiService>()),
  );

  // Initial Setup Cubit

  getIt.registerFactory<InitialSetupCubit>(
    () => InitialSetupCubit(getIt<UserRepository>()),
  );
  // Activities

  getIt.registerLazySingleton<ActivityApiService>(
    () => ActivityApiService(getIt<Dio>()),
  );

  getIt.registerLazySingleton<ActivityRepository>(
    () => ActivityRepository(getIt<ActivityApiService>()),
  );

  // Categories

  getIt.registerLazySingleton<CategoryApiService>(
    () => CategoryApiService(getIt<Dio>()),
  );

  getIt.registerLazySingleton<CategoryRepository>(
    () => CategoryRepository(getIt<CategoryApiService>()),
  );

  // Dashboard

  getIt.registerLazySingleton<DashboardApiService>(
    () => DashboardApiService(getIt<Dio>()),
  );

  getIt.registerLazySingleton<DashboardRepository>(
    () => DashboardRepository(getIt<DashboardApiService>()),
  );

  // Cubits

  getIt.registerFactory<ActivitiesCubit>(
    () => ActivitiesCubit(
      getIt<ActivityRepository>(),
      getIt<CategoryRepository>(),
    ),
  );

  getIt.registerFactory<CategoriesCubit>(
    () => CategoriesCubit(getIt<CategoryRepository>()),
  );

  getIt.registerFactory<DashboardCubit>(
    () => DashboardCubit(getIt<DashboardRepository>()),
  );
  // Focus API Service

  getIt.registerLazySingleton<FocusApiService>(
    () => FocusApiService(getIt<Dio>()),
  );

  // Focus Repository

  getIt.registerLazySingleton<FocusRepository>(
    () => FocusRepository(getIt<FocusApiService>()),
  );

  // Focus Cubit

  getIt.registerFactory<FocusCubit>(
    () => FocusCubit(getIt<FocusRepository>(), getIt<ActivityRepository>()),
  );
  // =====================================================
  // TASKS & GOALS
  // =====================================================

  getIt.registerLazySingleton<TaskApiService>(
    () => TaskApiService(getIt<Dio>()),
  );

  getIt.registerLazySingleton<GoalApiService>(
    () => GoalApiService(getIt<Dio>()),
  );

  getIt.registerLazySingleton<TaskRepository>(
    () => TaskRepository(getIt<TaskApiService>()),
  );

  getIt.registerLazySingleton<GoalRepository>(
    () => GoalRepository(getIt<GoalApiService>()),
  );

  getIt.registerFactory<TasksCubit>(
    () => TasksCubit(
      getIt<TaskRepository>(),
      getIt<GoalRepository>(),
      getIt<ActivityRepository>(),
    ),
  );
  // =====================================================
  // PLANNER & AI
  // =====================================================

  getIt.registerLazySingleton<PlannerApiService>(
    () => PlannerApiService(getIt<Dio>()),
  );

  getIt.registerLazySingleton<PlannerRepository>(
    () => PlannerRepository(getIt<PlannerApiService>()),
  );

  getIt.registerLazySingleton<AiApiService>(() => AiApiService(getIt<Dio>()));

  getIt.registerLazySingleton<AiRepository>(
    () => AiRepository(getIt<AiApiService>()),
  );

  getIt.registerFactory<PlannerCubit>(
    () => PlannerCubit(
      getIt<PlannerRepository>(),
      getIt<AiRepository>(),
      getIt<ActivityRepository>(),
      getIt<TaskRepository>(),
    ),
  );
  // =====================================================
  // SETTINGS & PROFILE
  // =====================================================

  getIt.registerLazySingleton<SettingsApiService>(
    () => SettingsApiService(getIt<Dio>()),
  );

  getIt.registerLazySingleton<SettingsRepository>(
    () => SettingsRepository(getIt<SettingsApiService>()),
  );

  getIt.registerFactory<SettingsCubit>(
    () => SettingsCubit(getIt<SettingsRepository>()),
  );

  // =====================================================
  // NOTIFICATIONS
  // =====================================================

  getIt.registerFactory<NotificationsCubit>(
    () => NotificationsCubit(getIt<SettingsRepository>()),
  );

  // =====================================================
  // ANALYTICS
  // =====================================================

  getIt.registerFactory<AnalyticsCubit>(
    () => AnalyticsCubit(
      getIt<FocusRepository>(),
      getIt<ActivityRepository>(),
      getIt<TaskRepository>(),
      getIt<GoalRepository>(),
    ),
  );

  // =====================================================
  // AI INSIGHTS
  // =====================================================

  getIt.registerFactory<AiInsightsCubit>(
    () => AiInsightsCubit(getIt<AiRepository>()),
  );
}
