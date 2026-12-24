import 'package:flutter/material.dart';

import '../../../../core/themes/app_radius.dart';
import '../../../../core/themes/app_spacing.dart';

import '../../../../core/utils/extensions/context_extensions.dart';
import '../../../../core/utils/localized_time_formatter.dart';

import '../../../../core/widgets/animations/app_motion.dart';

import '../../../../core/widgets/cards/app_card.dart';

class WeeklyActivityChart extends StatefulWidget {
  const WeeklyActivityChart({super.key, required this.values});

  final Map<DateTime, int> values;

  @override
  State<WeeklyActivityChart> createState() => _WeeklyActivityChartState();
}

class _WeeklyActivityChartState extends State<WeeklyActivityChart> {
  DateTime? _selectedDate;

  DateTime _dateOnly(DateTime date) {
    return DateTime(date.year, date.month, date.day);
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colorScheme;

    final l10n = context.l10n;

    final localizations = MaterialLocalizations.of(context);

    final ar = Localizations.localeOf(context).languageCode == 'ar';

    final today = _dateOnly(DateTime.now());

    final normalized = <DateTime, int>{};

    for (final entry in widget.values.entries) {
      final date = _dateOnly(entry.key);

      final seconds = entry.value < 0 ? 0 : entry.value;

      normalized[date] = (normalized[date] ?? 0) + seconds;
    }

    final days = List.generate(
      7,
      (index) => DateTime(today.year, today.month, today.day - 6 + index),
    );

    final values = {for (final date in days) date: normalized[date] ?? 0};

    final total = values.values.fold<int>(0, (sum, value) => sum + value);

    final maximum = values.values.fold<int>(
      0,
      (highest, value) => value > highest ? value : highest,
    );

    final selected = values.containsKey(_selectedDate) ? _selectedDate : null;

    final shownSeconds = selected == null ? total : values[selected] ?? 0;

    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,

        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  selected == null
                      ? l10n.lastSevenDays
                      : localizations.formatMediumDate(selected),

                  style: context.textTheme.bodyMedium,
                ),
              ),

              if (selected != null)
                IconButton(
                  onPressed: () {
                    setState(() {
                      _selectedDate = null;
                    });
                  },

                  tooltip: ar ? 'عرض الأسبوع بالكامل' : 'Show full week',

                  icon: const Icon(Icons.close_rounded, size: 19),
                ),
            ],
          ),

          AppSpacing.vertical8,

          AnimatedSwitcher(
            duration: AppMotion.duration(context),

            child: Text(
              LocalizedTimeFormatter.duration(context, shownSeconds),

              key: ValueKey((selected, shownSeconds)),

              style: context.textTheme.headlineMedium?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
          ),

          AppSpacing.vertical4,

          Text(
            selected == null
                ? l10n.totalTrackedTime
                : ar
                ? 'الوقت المسجل في اليوم'
                : 'Time tracked on this day',

            style: context.textTheme.bodySmall?.copyWith(
              color: colors.onSurfaceVariant,
            ),
          ),

          AppSpacing.vertical24,

          SizedBox(
            height: 190,

            child: Row(
              crossAxisAlignment: CrossAxisAlignment.end,

              children: [
                for (final day in days)
                  Expanded(
                    child: _DayColumn(
                      day: day,

                      seconds: values[day]!,

                      maximum: maximum,

                      isToday: DateUtils.isSameDay(day, today),

                      isSelected: DateUtils.isSameDay(day, selected),

                      hasSelection: selected != null,

                      onTap: () {
                        setState(() {
                          _selectedDate = DateUtils.isSameDay(day, selected)
                              ? null
                              : day;
                        });
                      },
                    ),
                  ),
              ],
            ),
          ),

          AppSpacing.vertical16,

          const Divider(),

          AppSpacing.vertical12,

          Row(
            children: [
              Expanded(
                child: _ChartMetric(
                  label: ar ? 'المتوسط اليومي' : 'Daily average',

                  value: LocalizedTimeFormatter.duration(context, total ~/ 7),
                ),
              ),

              AppSpacing.horizontal16,

              Expanded(
                child: _ChartMetric(
                  label: ar ? 'أعلى وقت يومي' : 'Best day',

                  value: LocalizedTimeFormatter.duration(context, maximum),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _DayColumn extends StatelessWidget {
  const _DayColumn({
    required this.day,
    required this.seconds,
    required this.maximum,
    required this.isToday,
    required this.isSelected,
    required this.hasSelection,
    required this.onTap,
  });

  final DateTime day;

  final int seconds;
  final int maximum;

  final bool isToday;
  final bool isSelected;
  final bool hasSelection;

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.colorScheme;

    final localizations = MaterialLocalizations.of(context);

    final progress = maximum <= 0
        ? 0.0
        : (seconds / maximum).clamp(0.0, 1.0).toDouble();

    final highlighted = isSelected || (isToday && !hasSelection);

    final barColor = highlighted
        ? colors.primary
        : hasSelection
        ? colors.secondary.withValues(alpha: 0.45)
        : colors.secondary;

    final weekday = localizations.narrowWeekdays[day.weekday % 7];

    final description =
        '${localizations.formatFullDate(day)} · '
        '${LocalizedTimeFormatter.duration(context, seconds)}';

    return Semantics(
      button: true,
      selected: isSelected,

      label: description,

      child: Tooltip(
        message: description,

        child: InkWell(
          borderRadius: AppRadius.chipRadius,

          onTap: onTap,

          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4),

            child: Column(
              children: [
                Expanded(
                  child: TweenAnimationBuilder<double>(
                    tween: Tween<double>(begin: 0, end: progress),

                    duration: AppMotion.duration(
                      context,
                      const Duration(milliseconds: 650),
                    ),

                    curve: Curves.easeOutCubic,

                    builder: (context, value, child) {
                      return Container(
                        alignment: Alignment.bottomCenter,

                        decoration: BoxDecoration(
                          color: colors.surfaceContainerHighest,

                          borderRadius: AppRadius.chipRadius,
                        ),

                        child: FractionallySizedBox(
                          heightFactor: value,

                          widthFactor: 1,

                          child: AnimatedContainer(
                            duration: AppMotion.duration(context),

                            decoration: BoxDecoration(
                              color: barColor,

                              borderRadius: AppRadius.chipRadius,
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                ),

                AppSpacing.vertical12,

                Text(
                  weekday,

                  style: context.textTheme.labelMedium?.copyWith(
                    fontWeight: highlighted ? FontWeight.w700 : FontWeight.w400,

                    color: highlighted
                        ? colors.primary
                        : colors.onSurfaceVariant,
                  ),
                ),

                AppSpacing.vertical4,

                Text(
                  '${day.day}',

                  style: context.textTheme.labelSmall?.copyWith(
                    color: highlighted
                        ? colors.primary
                        : colors.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _ChartMetric extends StatelessWidget {
  const _ChartMetric({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,

      children: [
        Text(
          label,

          style: context.textTheme.bodySmall?.copyWith(
            color: context.colorScheme.onSurfaceVariant,
          ),
        ),

        AppSpacing.vertical8,

        FittedBox(
          fit: BoxFit.scaleDown,

          child: Text(
            value,

            style: context.textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ],
    );
  }
}
