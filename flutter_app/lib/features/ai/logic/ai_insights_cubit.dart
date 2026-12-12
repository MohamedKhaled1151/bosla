import 'package:dio/dio.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/data/repositories/ai/ai_repository.dart';

class AiInsightsState {
  const AiInsightsState({
    this.insights,
    this.recommendations,
    this.history,
    this.isLoading = true,
    this.isAnalyzing = false,
    this.isSaving = false,
    this.error,
  });

  final Object? insights;
  final Object? recommendations;
  final Object? history;

  final bool isLoading;
  final bool isAnalyzing;
  final bool isSaving;

  final String? error;

  bool get isBusy => isLoading || isAnalyzing || isSaving;

  AiInsightsState copyWith({
    Object? insights,
    Object? recommendations,
    Object? history,
    bool? isLoading,
    bool? isAnalyzing,
    bool? isSaving,
    String? error,
    bool clearError = false,
  }) {
    return AiInsightsState(
      insights: insights ?? this.insights,
      recommendations: recommendations ?? this.recommendations,
      history: history ?? this.history,
      isLoading: isLoading ?? this.isLoading,
      isAnalyzing: isAnalyzing ?? this.isAnalyzing,
      isSaving: isSaving ?? this.isSaving,
      error: clearError ? null : error ?? this.error,
    );
  }
}

class AiInsightsCubit extends Cubit<AiInsightsState> {
  AiInsightsCubit(this._repository) : super(const AiInsightsState());

  final AiRepository _repository;

  bool _locked = false;

  Future<void> load() async {
    if (_locked || isClosed) return;

    _locked = true;

    emit(state.copyWith(isLoading: true, clearError: true));

    try {
      await _refresh();
    } catch (error) {
      _emitError(error);
    } finally {
      _locked = false;

      if (!isClosed) {
        emit(state.copyWith(isLoading: false));
      }
    }
  }

  Future<void> _refresh() async {
    final result = await (
      _repository.getInsights(),
      _repository.getRecommendations(),
      _repository.getAnalysisHistory(),
    ).wait;

    if (isClosed) return;

    emit(
      AiInsightsState(
        insights: result.$1,
        recommendations: result.$2,
        history: result.$3,
        isLoading: state.isLoading,
        isAnalyzing: state.isAnalyzing,
        isSaving: state.isSaving,
      ),
    );
  }

  Future<bool> analyzeLastSevenDays() {
    final now = DateTime.now();

    final end = DateTime(now.year, now.month, now.day);

    final start = DateTime(now.year, now.month, now.day - 6);

    return analyzeBehavior(startDate: start, endDate: end);
  }

  Future<bool> analyzeBehavior({
    required DateTime startDate,
    required DateTime endDate,
  }) async {
    if (_locked || isClosed) return false;

    if (endDate.isBefore(startDate)) {
      emit(state.copyWith(error: 'Invalid analysis date range.'));

      return false;
    }

    _locked = true;

    emit(state.copyWith(isAnalyzing: true, clearError: true));

    try {
      await _repository.analyzeBehavior(startDate: startDate, endDate: endDate);

      await _refresh();

      return !isClosed;
    } catch (error) {
      _emitError(error);

      return false;
    } finally {
      _locked = false;

      if (!isClosed) {
        emit(state.copyWith(isAnalyzing: false));
      }
    }
  }

  Future<bool> respondToRecommendation({
    required String id,
    required bool accepted,
  }) {
    return _execute(() async {
      await _repository.respondToRecommendation(
        recommendationId: id,
        accepted: accepted,
      );
    });
  }

  Future<bool> applyRecommendation(String id) {
    return _execute(() async {
      await _repository.applyRecommendation(id);
    });
  }

  Future<bool> _execute(Future<void> Function() action) async {
    if (_locked || isClosed) return false;

    _locked = true;

    emit(state.copyWith(isSaving: true, clearError: true));

    try {
      await action();
      await _refresh();

      return !isClosed;
    } catch (error) {
      _emitError(error);

      return false;
    } finally {
      _locked = false;

      if (!isClosed) {
        emit(state.copyWith(isSaving: false));
      }
    }
  }

  void _emitError(Object error) {
    if (isClosed) return;

    String message = 'Unable to complete AI operation.';

    if (error is DioException) {
      final data = error.response?.data;

      if (data is Map) {
        final details = data['error'];

        if (details is Map && details['message'] is String) {
          message = details['message'] as String;
        } else if (data['detail'] is String) {
          message = data['detail'] as String;
        }
      }

      if (error.type == DioExceptionType.receiveTimeout) {
        message = 'Request timed out. Refresh before retrying.';
      }
    }

    emit(state.copyWith(error: message));
  }
}
