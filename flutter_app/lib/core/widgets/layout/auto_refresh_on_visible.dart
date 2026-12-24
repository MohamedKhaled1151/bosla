
import 'package:flutter/material.dart';

class AutoRefreshOnVisible extends StatefulWidget {
  const AutoRefreshOnVisible({
    super.key,
    required this.onRefresh,
    required this.child,
  });

  final Future<void> Function() onRefresh;
  final Widget child;

  @override
  State<AutoRefreshOnVisible> createState() =>
      _AutoRefreshOnVisibleState();
}

class _AutoRefreshOnVisibleState
    extends State<AutoRefreshOnVisible>
    with WidgetsBindingObserver {
  bool? _visible;

  bool _scheduled = false;
  bool _refreshing = false;

  @override
  void initState() {
    super.initState();

    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();

    final tickerEnabled =
        TickerMode.valuesOf(context).enabled;

    final routeIsCurrent =
        ModalRoute.isCurrentOf(context) ?? true;

    final visible = tickerEnabled && routeIsCurrent;

    if (_visible == false && visible) {
      _scheduleRefresh();
    }

    _visible = visible;
  }

  @override
  void didChangeAppLifecycleState(
      AppLifecycleState state,
      ) {
    if (state == AppLifecycleState.resumed &&
        _visible == true) {
      _scheduleRefresh();
    }
  }

  void _scheduleRefresh() {
    if (_scheduled || _refreshing) return;

    _scheduled = true;

    WidgetsBinding.instance.addPostFrameCallback(
          (_) async {
        _scheduled = false;

        if (!mounted || _visible != true) return;

        _refreshing = true;

        try {
          await widget.onRefresh();
        } catch (error, stackTrace) {
          FlutterError.reportError(
            FlutterErrorDetails(
              exception: error,
              stack: stackTrace,
              library: 'Bosla refresh',
            ),
          );
        } finally {
          _refreshing = false;
        }
      },
    );

    WidgetsBinding.instance.ensureVisualUpdate();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);

    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return widget.child;
  }
}