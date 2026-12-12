import 'package:equatable/equatable.dart';

class DashboardState extends Equatable {
  const DashboardState({
    this.isLoading = false,
    this.firstName = '',
    this.dashboardData = const {},
    this.errorMessage,
  });

  final bool isLoading;
  final String firstName;
  final Map<String, dynamic> dashboardData;
  final String? errorMessage;

  @override
  List<Object?> get props => [
    isLoading,
    firstName,
    dashboardData,
    errorMessage,
  ];
}
