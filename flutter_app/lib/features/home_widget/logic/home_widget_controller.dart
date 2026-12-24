import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'package:go_router/go_router.dart';

import '../../../core/di/injection.dart';

import '../../../core/routing/app_routes.dart';
import '../../../core/routing/route_guards.dart';

import '../../../core/storage/secure_storage_service.dart';

import '../../../core/data/models/focus/focus_launch_arguments.dart';

import '../../../core/data/repositories/task/task_repository.dart';
import '../../../core/data/repositories/focus/focus_repository.dart';

class HomeWidgetController with WidgetsBindingObserver {
  HomeWidgetController(this.router);

  final GoRouter router;

  static const _channel = MethodChannel('bosla/home_widget');

  final RouteGuards _guards = getIt<RouteGuards>();

  static HomeWidgetController? _instance;

  Timer? _timer;

  bool _arabic = false;
  bool _busy = false;
  bool _again = false;
  bool _closed = false;

  int _version = 0;

  bool get _supported =>
      !kIsWeb && defaultTargetPlatform == TargetPlatform.android;

  bool get _ready =>
      !_closed &&
      _guards.isAuthenticated &&
      _guards.isInitialSetupCompleted &&
      _guards.isOnboardingCompleted;

  static void refresh() {
    _instance?._schedule();
  }

  void attach() {
    if (!_supported) return;

    _instance = this;

    WidgetsBinding.instance.addObserver(this);

    _guards.addListener(_authChanged);

    router.routeInformationProvider.addListener(_routeChanged);

    _channel.setMethodCallHandler((call) async {
      if (call.method == 'wake') {
        _schedule();
      }

      return null;
    });

    _schedule();
  }

  void updateLanguage(bool arabic) {
    if (_arabic == arabic) return;

    _arabic = arabic;

    if (_supported) {
      _schedule();
    }
  }

  void _routeChanged() {
    _schedule();
  }

  void _authChanged() {
    _version++;

    if (_guards.authStatus == AuthStatus.unauthenticated) {
      unawaited(_clear());

      return;
    }

    _schedule();
  }

  Future<void> _clear() async {
    try {
      await _channel.invokeMethod<void>('clear');
    } on PlatformException catch (error) {
      debugPrint('Widget clear error: ${error.code}');
    } on MissingPluginException {
      debugPrint('Widget channel unavailable');
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed ||
        state == AppLifecycleState.inactive) {
      _schedule();
    }
  }

  void _schedule() {
    if (_closed || !_supported) return;

    _timer?.cancel();

    _timer = Timer(const Duration(milliseconds: 350), _sync);
  }

  Future<void> _sync() async {
    if (!_ready) return;

    if (_busy) {
      _again = true;
      return;
    }

    _busy = true;

    final version = _version;

    bool valid() {
      return _ready && version == _version;
    }

    try {
      final installed = await _channel.invokeMethod<bool>('installed');

      if (installed != true || !valid()) return;

      final owner = await getIt<SecureStorageService>().getUserId();

      if (!valid()) return;

      if (owner == null || owner.isEmpty) {
        await _clear();

        return;
      }

      final taskRepository = getIt<TaskRepository>();

      final focusRepository = getIt<FocusRepository>();

      final session = await focusRepository.getActiveSession();

      if (!valid()) return;

      final tasks = await taskRepository.getTasks();

      if (!valid()) return;

      final available = tasks
          .where((task) => !task.isCompleted && !task.isCancelled)
          .toList();

      available.sort((a, b) {
        if (a.isInProgress != b.isInProgress) {
          return a.isInProgress ? -1 : 1;
        }

        final first = a.scheduledDate;
        final second = b.scheduledDate;

        if (first != null && second != null) {
          final comparison = first.compareTo(second);

          if (comparison != 0) return comparison;
        }

        if (first != null && second == null) return -1;

        if (first == null && second != null) return 1;

        return a.title.compareTo(b.title);
      });

      final linkedTask = tasks
          .where((task) => task.id == session?.taskId)
          .firstOrNull;

      final rows = [
        for (final task in available) {'id': task.id, 'title': task.title},
      ];

      final pending = await _channel.invokeMapMethod<String, dynamic>(
        'consume',
      );

      if (!valid()) return;

      await _channel.invokeMethod<void>('sync', {
        'owner': owner,

        'ar': _arabic,

        'tasks': rows,

        'status': session?.status ?? '',

        'sessionTitle':
            linkedTask?.title ?? (_arabic ? 'جلسة عمل' : 'Work session'),
      });

      if (!valid() || pending == null) return;

      final action = pending['action'] as String?;

      final previousOwner = pending['owner'] as String?;

      final taskId = pending['taskId'] as String?;

      if (previousOwner != null &&
          previousOwner.isNotEmpty &&
          previousOwner != owner) {
        return;
      }

      if (session != null && session.isActive) {
        _openFocus();

        return;
      }

      if (action == 'start' &&
          previousOwner == owner &&
          taskId != null &&
          taskId.isNotEmpty) {
        final task = available.where((item) => item.id == taskId).firstOrNull;

        if (task != null) {
          _openFocus(
            FocusLaunchArguments(
              title: task.title,

              taskId: task.id,

              activityId: task.activityId,

              projectId: task.projectId,

              durationSeconds: task.estimatedDurationSeconds,

              quickTimer: true,
            ),
          );

          return;
        }
      }

      if (action == 'open' || action == 'start') {
        _openFocus();
      }
    } on MissingPluginException {
      debugPrint('Bosla widget channel is unavailable');
    } on PlatformException catch (error) {
      debugPrint('Bosla widget error: ${error.code}');
    } catch (error) {
      debugPrint(
        'Bosla widget synchronization failed: '
        '${error.runtimeType}',
      );
    } finally {
      _busy = false;

      if (_again && !_closed) {
        _again = false;

        _schedule();
      }
    }
  }

  void _openFocus([FocusLaunchArguments? arguments]) {
    if (!_ready) return;

    final location = router.routeInformationProvider.value.uri.path;

    if (location == AppRoutes.startFocus) {
      unawaited(
        router.pushReplacement<void>(AppRoutes.startFocus, extra: arguments),
      );

      return;
    }

    unawaited(router.push<void>(AppRoutes.startFocus, extra: arguments));
  }

  void dispose() {
    if (!_supported) return;

    _closed = true;
    _version++;

    _timer?.cancel();

    _guards.removeListener(_authChanged);

    router.routeInformationProvider.removeListener(_routeChanged);

    WidgetsBinding.instance.removeObserver(this);

    _channel.setMethodCallHandler(null);

    if (identical(_instance, this)) {
      _instance = null;
    }
  }
}
