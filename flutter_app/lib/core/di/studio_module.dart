import 'package:get_it/get_it.dart';

import '../networking/api_client.dart';

import '../data/datasources/remote/studio/studio_api_service.dart';

import '../data/repositories/activity/activity_repository.dart';
import '../data/repositories/studio/studio_repository.dart';

import '../../features/studio/logic/studio_cubit.dart';

void registerStudioDependencies(GetIt getIt) {
  getIt.registerLazySingleton<StudioApiService>(
        () => StudioApiService(getIt<ApiClient>()),
  );

  getIt.registerLazySingleton<StudioRepository>(
        () => StudioRepository(
      getIt<StudioApiService>(),
    ),
  );

  getIt.registerFactory<StudioCubit>(
        () => StudioCubit(
      getIt<StudioRepository>(),
      getIt<ActivityRepository>(),
    ),
  );
}