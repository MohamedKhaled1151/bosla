import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/data/repositories/settings/settings_repository.dart';

class NotificationsState {
  const NotificationsState({
    this.items = const [],
    this.isLoading = true,
    this.isSaving = false,
    this.error,
  });

  final List<Map<String, dynamic>> items;

  final bool isLoading;
  final bool isSaving;

  final String? error;

  static bool isRead(Map<String, dynamic> item) {
    return item['is_read'] == true ||
        item['read_at'] != null ||
        item['status'] == 'read';
  }

  int get unreadCount => items.where((item) => !isRead(item)).length;
}

class NotificationsCubit extends Cubit<NotificationsState> {
  NotificationsCubit(this._repository) : super(const NotificationsState());

  final SettingsRepository _repository;

  bool _busy = false;

  Future<List<Map<String, dynamic>>> _fetch() async {
    final data = await _repository.getNotifications();

    if (data is! List) {
      throw const FormatException('Unexpected notifications response.');
    }

    return data.map((item) => Map<String, dynamic>.from(item as Map)).toList();
  }

  Future<void> load() async {
    if (_busy || isClosed) return;

    _busy = true;

    emit(NotificationsState(items: state.items, isLoading: true));

    try {
      final items = await _fetch();

      if (isClosed) return;

      emit(NotificationsState(items: items, isLoading: false));
    } catch (_) {
      if (isClosed) return;

      emit(
        NotificationsState(
          items: state.items,
          isLoading: false,
          error: 'Unable to load notifications.',
        ),
      );
    } finally {
      _busy = false;
    }
  }

  Future<void> markRead(String id) {
    return _execute(() => _repository.markNotificationRead(id));
  }

  Future<void> markAllRead() {
    return _execute(_repository.markAllNotificationsRead);
  }

  Future<void> _execute(Future<void> Function() action) async {
    if (_busy || isClosed) return;

    _busy = true;

    emit(
      NotificationsState(items: state.items, isLoading: false, isSaving: true),
    );

    try {
      await action();

      final items = await _fetch();

      if (isClosed) return;

      emit(NotificationsState(items: items, isLoading: false));
    } catch (_) {
      if (isClosed) return;

      emit(
        NotificationsState(
          items: state.items,
          isLoading: false,
          error: 'Unable to synchronize notifications.',
        ),
      );
    } finally {
      _busy = false;
    }
  }
}
