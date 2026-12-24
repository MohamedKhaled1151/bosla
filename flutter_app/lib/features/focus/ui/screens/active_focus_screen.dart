import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/themes/app_colors.dart';
import '../../../../core/themes/app_spacing.dart';

import '../../../../core/utils/extensions/context_extensions.dart';

import '../../../../core/widgets/cards/app_card.dart';
import '../../../../core/widgets/animations/app_motion.dart';

import '../../logic/focus_cubit.dart';
import '../../logic/focus_state.dart';

import '../widgets/focus_timer.dart';

class ActiveFocusScreen extends StatefulWidget {
  const ActiveFocusScreen({
    super.key,
    this.title,
  });

  final String? title;

  @override
  State<ActiveFocusScreen> createState() =>
      _ActiveFocusScreenState();
}

class _ActiveFocusScreenState extends State<ActiveFocusScreen> {
  bool _digital = false;

  bool get _ar =>
      Localizations.localeOf(context).languageCode == 'ar';

  String _text(String arabic, String english) {
    return _ar ? arabic : english;
  }

  Future<void> _finish() async {
    final cubit = context.read<FocusCubit>();

    final sessionId = cubit.state.session?.id;

    if (sessionId == null || cubit.state.isBusy) {
      return;
    }

    final save = await showDialog<bool>(
      context: context,

      builder: (dialogContext) {
        return AlertDialog(
          title: Text(
            _text('إنهاء الجلسة؟', 'End session?'),
          ),

          content: Text(
            _text(
              'حفظ الجلسة هيسجل الوقت الفعلي، وتقدر تكمل المهمة بعدين.',
              'Saving records your working time. You can continue the task later.',
            ),
          ),

          actions: [
            TextButton(
              onPressed: () {
                Navigator.pop(dialogContext);
              },

              child: Text(
                _text('استمرار', 'Keep going'),
              ),
            ),

            TextButton(
              onPressed: () {
                Navigator.pop(dialogContext, false);
              },

              child: Text(
                _text('إلغاء الجلسة', 'Cancel session'),

                style: TextStyle(
                  color: context.colorScheme.error,
                ),
              ),
            ),

            FilledButton(
              onPressed: () {
                Navigator.pop(dialogContext, true);
              },

              child: Text(
                _text('حفظ الجلسة', 'Save session'),
              ),
            ),
          ],
        );
      },
    );

    if (!mounted ||
        save == null ||
        cubit.isClosed ||
        cubit.state.session?.id != sessionId) {
      return;
    }

    await cubit.endSession(cancelled: !save);
  }

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<FocusCubit>();

    final colors = context.colorScheme;

    return BlocBuilder<FocusCubit, FocusState>(
      builder: (context, state) {
        final session = state.session;

        if (session == null) {
          return const SizedBox.shrink();
        }

        final busy =
            state.isBusy || state.isLoading || !state.isReady;

        final countdown = session.isFocus &&
            (session.targetDurationSeconds ?? 0) > 0;

        final seconds = countdown
            ? state.remainingSeconds
            : state.elapsedSeconds;

        final presence = state.presenceCheck;

        final activityName =
        state.activityName(session.activityId);

        return Scaffold(
          appBar: AppBar(
            title: Text(
              session.isPaused
                  ? _text('متوقفة مؤقتًا', 'Paused')
                  : countdown
                  ? _text('جلسة تركيز', 'Focus session')
                  : _text('ساعة الإيقاف', 'Stopwatch'),
            ),

            actions: [
              IconButton(
                tooltip: _text(
                  'تغيير شكل المؤقت',
                  'Change timer style',
                ),

                onPressed: () {
                  setState(() {
                    _digital = !_digital;
                  });
                },

                icon: Icon(
                  _digital
                      ? Icons.timelapse_rounded
                      : Icons.pin_outlined,
                ),
              ),

              IconButton(
                tooltip: _text('مزامنة', 'Sync'),

                onPressed: state.isBusy || state.isLoading
                    ? null
                    : cubit.initialize,

                icon: const Icon(Icons.sync_rounded),
              ),
            ],
          ),

          body: SafeArea(
            child: ListView(
              padding: AppSpacing.screenPadding,

              children: [
                if (state.isLoading || state.isBusy) ...[
                  const LinearProgressIndicator(),

                  AppSpacing.vertical12,
                ],

                Text(
                  widget.title ?? activityName,

                  textAlign: TextAlign.center,

                  style: context.textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                ),

                if (widget.title != null) ...[
                  AppSpacing.vertical8,

                  Text(
                    activityName,

                    textAlign: TextAlign.center,

                    style: context.textTheme.bodyMedium?.copyWith(
                      color: colors.onSurfaceVariant,
                    ),
                  ),
                ],

                if (state.errorMessage != null) ...[
                  AppSpacing.vertical16,

                  Text(
                    state.errorMessage!,

                    textAlign: TextAlign.center,

                    style: TextStyle(color: colors.error),
                  ),
                ],

                if (presence != null &&
                    presence.isPending &&
                    !presence.isExpired) ...[
                  AppSpacing.vertical16,

                  AppCard(
                    child: Column(
                      children: [
                        Icon(
                          Icons.notifications_active_outlined,
                          color: colors.primary,
                          size: 30,
                        ),

                        AppSpacing.vertical12,

                        Text(
                          _text(
                            'لسه مركز في شغلك؟',
                            'Are you still focused?',
                          ),

                          style: context.textTheme.titleMedium,
                        ),

                        AppSpacing.vertical12,

                        Wrap(
                          spacing: 12,
                          runSpacing: 8,

                          children: [
                            FilledButton(
                              onPressed: busy
                                  ? null
                                  : () {
                                cubit.respondToPresence(
                                  true,
                                );
                              },

                              child: Text(
                                _text('أيوه', 'Yes'),
                              ),
                            ),

                            TextButton(
                              onPressed: busy
                                  ? null
                                  : () {
                                cubit.respondToPresence(
                                  false,
                                );
                              },

                              child: Text(
                                _text('اتشتت', 'Distracted'),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ],

                AppSpacing.vertical32,

                AnimatedSwitcher(
                  duration: AppMotion.duration(context),

                  child: _digital
                      ? Padding(
                    key: const ValueKey('digital'),

                    padding: const EdgeInsets.symmetric(
                      vertical: 56,
                    ),

                    child: FittedBox(
                      fit: BoxFit.scaleDown,

                      child: Text(
                        formatFocusTime(seconds),

                        textDirection: TextDirection.ltr,

                        style: context.textTheme.displayLarge
                            ?.copyWith(
                          fontWeight: FontWeight.w700,

                          color: session.isPaused
                              ? AppColors.warning
                              : colors.onSurface,

                          fontFeatures: const [
                            FontFeature.tabularFigures(),
                          ],
                        ),
                      ),
                    ),
                  )
                      : Directionality(
                    key: const ValueKey('circle'),

                    textDirection: TextDirection.ltr,

                    child: FocusTimer(
                      seconds: seconds,

                      isFocus: countdown,

                      isPaused: session.isPaused,

                      progress: state.progress,
                    ),
                  ),
                ),

                if (countdown && seconds == 0) ...[
                  AppSpacing.vertical12,

                  Text(
                    _text(
                      'وصلت للمدة المحددة، تسجيل الوقت مستمر حتى إنهاء الجلسة.',
                      'Target reached. Tracking continues until you end the session.',
                    ),

                    textAlign: TextAlign.center,

                    style: context.textTheme.bodyMedium?.copyWith(
                      color: AppColors.success,
                    ),
                  ),
                ],

                AppSpacing.vertical24,

                AppCard(
                  child: Row(
                    children: [
                      Expanded(
                        child: _SessionMetric(
                          title: _text('وقت العمل', 'Work time'),

                          value: formatFocusTime(
                            state.elapsedSeconds,
                          ),

                          color: colors.primary,
                        ),
                      ),

                      SizedBox(
                        height: 42,

                        child: VerticalDivider(
                          color: colors.outlineVariant,
                        ),
                      ),

                      Expanded(
                        child: _SessionMetric(
                          title: _text('وقت التوقف', 'Paused'),

                          value: formatFocusTime(
                            state.pausedSeconds,
                          ),

                          color: AppColors.warning,
                        ),
                      ),
                    ],
                  ),
                ),

                AppSpacing.vertical24,

                FilledButton.icon(
                  onPressed: busy
                      ? null
                      : session.isPaused
                      ? cubit.resumeSession
                      : cubit.pauseSession,

                  icon: Icon(
                    session.isPaused
                        ? Icons.play_arrow_rounded
                        : Icons.pause_rounded,

                    size: 28,
                  ),

                  label: Text(
                    session.isPaused
                        ? _text('استكمال', 'Resume')
                        : _text('إيقاف مؤقت', 'Pause'),
                  ),
                ),

                AppSpacing.vertical12,

                OutlinedButton.icon(
                  onPressed: busy ? null : _finish,

                  icon: const Icon(
                    Icons.check_circle_outline_rounded,
                    color: AppColors.success,
                  ),

                  label: Text(
                    _text('إنهاء الجلسة', 'End session'),
                  ),
                ),

                AppSpacing.vertical12,

                TextButton.icon(
                  onPressed: busy ||
                      !session.isRunning ||
                      (presence != null &&
                          presence.isPending &&
                          !presence.isExpired)
                      ? null
                      : cubit.requestPresenceCheck,

                  icon: const Icon(
                    Icons.notifications_none_rounded,
                  ),

                  label: Text(
                    _text(
                      'التحقق من الحضور',
                      'Presence check',
                    ),
                  ),
                ),

                AppSpacing.vertical8,

                Text(
                  _text(
                    'تقدر تخرج من الشاشة وترجع للجلسة من الرئيسية.',
                    'You can leave this screen and return from Home.',
                  ),

                  textAlign: TextAlign.center,

                  style: context.textTheme.bodySmall?.copyWith(
                    color: colors.onSurfaceVariant,
                  ),
                ),

                AppSpacing.vertical16,
              ],
            ),
          ),
        );
      },
    );
  }
}

class _SessionMetric extends StatelessWidget {
  const _SessionMetric({
    required this.title,
    required this.value,
    required this.color,
  });

  final String title;
  final String value;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,

      children: [
        Text(
          title,

          textAlign: TextAlign.center,

          style: context.textTheme.bodySmall,
        ),

        AppSpacing.vertical8,

        FittedBox(
          fit: BoxFit.scaleDown,

          child: Text(
            value,

            textDirection: TextDirection.ltr,

            style: context.textTheme.titleLarge?.copyWith(
              color: color,

              fontWeight: FontWeight.w600,

              fontFeatures: const [
                FontFeature.tabularFigures(),
              ],
            ),
          ),
        ),
      ],
    );
  }
}