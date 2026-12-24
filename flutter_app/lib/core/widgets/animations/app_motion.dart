import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../constants/app_durations.dart';

abstract final class AppMotion {
  static bool enabled(BuildContext context) {
    return !MediaQuery.disableAnimationsOf(context);
  }

  static Duration duration(
    BuildContext context, [
    Duration value = AppDurations.normal,
  ]) {
    return enabled(context) ? value : Duration.zero;
  }

  static void tap() {
    HapticFeedback.selectionClick();
  }

  static void success() {
    HapticFeedback.lightImpact();
  }
}

class FadeSlide extends StatelessWidget {
  const FadeSlide({
    super.key,
    required this.child,
    this.duration = AppDurations.slow,
    this.offset = 12,
  });

  final Widget child;
  final Duration duration;
  final double offset;

  @override
  Widget build(BuildContext context) {
    if (!AppMotion.enabled(context)) return child;

    return TweenAnimationBuilder<double>(
      tween: Tween<double>(begin: 0, end: 1),
      duration: duration,
      curve: Curves.easeOutCubic,
      child: child,
      builder: (context, value, child) {
        return Opacity(
          opacity: value,
          child: Transform.translate(
            offset: Offset(0, offset * (1 - value)),
            child: child,
          ),
        );
      },
    );
  }
}

class AnimatedProgress extends StatelessWidget {
  const AnimatedProgress({
    super.key,
    required this.value,
    required this.builder,
  });

  final double value;
  final Widget Function(double value) builder;

  @override
  Widget build(BuildContext context) {
    final target = value.isFinite ? value.clamp(0.0, 1.0).toDouble() : 0.0;

    if (!AppMotion.enabled(context)) {
      return builder(target);
    }

    return TweenAnimationBuilder<double>(
      tween: Tween<double>(begin: 0, end: target),
      duration: AppDurations.slow,
      curve: Curves.easeOutCubic,
      builder: (_, value, child) => builder(value),
    );
  }
}

class AnimatedPress extends StatefulWidget {
  const AnimatedPress({
    super.key,
    required this.child,
    this.enabled = true,
    this.scale = 0.97,
  });

  final Widget child;
  final bool enabled;
  final double scale;

  @override
  State<AnimatedPress> createState() => _AnimatedPressState();
}

class _AnimatedPressState extends State<AnimatedPress> {
  bool _pressed = false;

  void _update(bool value) {
    if (_pressed == value) return;

    setState(() => _pressed = value);
  }

  @override
  void didUpdateWidget(covariant AnimatedPress oldWidget) {
    super.didUpdateWidget(oldWidget);

    if (!widget.enabled) {
      _pressed = false;
    }
  }

  @override
  Widget build(BuildContext context) {
    if (!AppMotion.enabled(context)) {
      return widget.child;
    }

    return Listener(
      onPointerDown: widget.enabled ? (_) => _update(true) : null,
      onPointerUp: (_) => _update(false),
      onPointerCancel: (_) => _update(false),
      child: AnimatedScale(
        scale: widget.enabled && _pressed ? widget.scale : 1,
        duration: AppDurations.instant,
        curve: Curves.easeOut,
        child: widget.child,
      ),
    );
  }
}
