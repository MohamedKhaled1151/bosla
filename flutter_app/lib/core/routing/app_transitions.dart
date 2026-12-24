import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../constants/app_durations.dart';
import '../widgets/animations/app_motion.dart';

abstract final class AppTransitions {
  static Widget transition(
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) {
    if (!AppMotion.enabled(context)) {
      return child;
    }

    final curvedAnimation = animation.drive(
      CurveTween(curve: Curves.easeOutCubic),
    );

    final slideAnimation = curvedAnimation.drive(
      Tween<Offset>(begin: const Offset(0, 0.035), end: Offset.zero),
    );

    return FadeTransition(
      opacity: curvedAnimation,

      child: SlideTransition(position: slideAnimation, child: child),
    );
  }

  static Page<T> page<T>({
    required BuildContext context,
    required GoRouterState state,
    required Widget child,
  }) {
    return CustomTransitionPage<T>(
      key: state.pageKey,

      child: child,

      transitionDuration: AppMotion.duration(
        context,
        AppDurations.pageTransition,
      ),

      reverseTransitionDuration: AppMotion.duration(context, AppDurations.fast),

      transitionsBuilder: transition,
    );
  }

  static Route<T> route<T>({required WidgetBuilder builder}) {
    return PageRouteBuilder<T>(
      transitionDuration: AppDurations.pageTransition,

      reverseTransitionDuration: AppDurations.fast,

      pageBuilder: (context, animation, secondaryAnimation) {
        return builder(context);
      },

      transitionsBuilder: transition,
    );
  }
}
