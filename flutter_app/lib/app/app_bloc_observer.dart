import 'package:flutter/foundation.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

class AppBlocObserver extends BlocObserver {
  const AppBlocObserver();

  @override
  void onCreate(BlocBase<dynamic> bloc) {
    super.onCreate(bloc);

    if (kDebugMode) {
      debugPrint('[BLOC CREATED] ${bloc.runtimeType}');
    }
  }

  @override
  void onChange(BlocBase<dynamic> bloc, Change<dynamic> change) {
    super.onChange(bloc, change);

    if (kDebugMode) {
      debugPrint(
        '[BLOC CHANGE] ${bloc.runtimeType}: '
        '${change.currentState.runtimeType} '
        '-> ${change.nextState.runtimeType}',
      );
    }
  }

  @override
  void onError(BlocBase<dynamic> bloc, Object error, StackTrace stackTrace) {
    if (kDebugMode) {
      debugPrint(
        '[BLOC ERROR] ${bloc.runtimeType}: '
        '${error.runtimeType}',
      );
    }

    super.onError(bloc, error, stackTrace);
  }

  @override
  void onClose(BlocBase<dynamic> bloc) {
    if (kDebugMode) {
      debugPrint('[BLOC CLOSED] ${bloc.runtimeType}');
    }

    super.onClose(bloc);
  }
}
