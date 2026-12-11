import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'app/app.dart';
import 'app/app_bloc_observer.dart';

import 'core/config/app_config.dart';
import 'core/di/injection.dart';
import 'core/routing/route_guards.dart';
import 'core/storage/preferences_service.dart';

Future<void> bootstrap() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Validate application configuration.
  AppConfig.baseUrl;

  // Initialize Bloc Observer.
  Bloc.observer = const AppBlocObserver();

  // Initialize Dependency Injection.
  await setupDependencyInjection();

  // Read saved application preferences.
  final preferences = getIt<PreferencesService>();

  // Initialize navigation guards.
  final guards = getIt<RouteGuards>();

  guards.initialize(onboardingCompleted: preferences.isOnboardingCompleted);

  // Run application.
  runApp(const BoslaApp());
}
