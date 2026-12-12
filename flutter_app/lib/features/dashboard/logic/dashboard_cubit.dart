import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/data/repositories/dashboard/dashboard_repository.dart';

import 'dashboard_state.dart';

class DashboardCubit extends Cubit<DashboardState> {
  DashboardCubit(this._repository) : super(const DashboardState());

  final DashboardRepository _repository;

  Future<void> loadDashboard() async {
    if (state.isLoading || isClosed) return;

    emit(
      DashboardState(
        isLoading: true,
        firstName: state.firstName,
        dashboardData: state.dashboardData,
      ),
    );

    try {
      final results = await Future.wait([
        _repository.getProfile(),
        _repository.getDashboard(),
      ]);

      if (isClosed) return;

      emit(
        DashboardState(
          firstName: results[0]['first_name'] as String? ?? '',
          dashboardData: results[1],
        ),
      );
    } catch (_) {
      if (isClosed) return;

      emit(
        DashboardState(
          firstName: state.firstName,
          dashboardData: state.dashboardData,
          errorMessage: 'Unable to load dashboard.',
        ),
      );
    }
  }
}
