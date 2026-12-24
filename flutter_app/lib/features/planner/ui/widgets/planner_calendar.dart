import 'package:flutter/material.dart';

import '../../../../core/constants/app_durations.dart';
import '../../../../core/themes/app_radius.dart';
import '../../../../core/themes/app_spacing.dart';
import '../../../../core/utils/extensions/context_extensions.dart';
import '../../../../core/widgets/cards/app_card.dart';

class PlannerCalendar extends StatelessWidget {
  const PlannerCalendar({
    super.key,
    required this.selectedDate,
    required this.onDateSelected,
    required this.enabled,
  });

  final DateTime selectedDate;
  final ValueChanged<DateTime> onDateSelected;
  final bool enabled;

  DateTime _shift(int days) {
    return DateTime(
      selectedDate.year,
      selectedDate.month,
      selectedDate.day + days,
    );
  }

  Future<void> _pickDate(BuildContext context) async {
    final firstDate = DateTime(2020);
    final lastDate = DateTime(2100, 12, 31);

    final initialDate = selectedDate.isBefore(firstDate)
        ? firstDate
        : selectedDate.isAfter(lastDate)
        ? lastDate
        : selectedDate;

    final date = await showDatePicker(
      context: context,
      initialDate: initialDate,
      firstDate: firstDate,
      lastDate: lastDate,
    );

    if (!context.mounted || date == null) return;

    onDateSelected(date);
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colorScheme;
    final localizations = MaterialLocalizations.of(context);

    final today = DateTime.now();

    final start = _shift(1 - selectedDate.weekday);

    return AppCard(
      child: Column(
        children: [
          Row(
            children: [
              IconButton(
                tooltip: localizations.previousMonthTooltip,
                onPressed: enabled
                    ? () => onDateSelected(_shift(-7))
                    : null,
                icon: const Icon(Icons.chevron_left_rounded),
              ),

              Expanded(
                child: TextButton.icon(
                  onPressed: enabled
                      ? () => _pickDate(context)
                      : null,
                  icon: const Icon(
                    Icons.calendar_month_outlined,
                  ),
                  label: Text(
                    localizations.formatMonthYear(selectedDate),
                    textAlign: TextAlign.center,
                  ),
                ),
              ),

              IconButton(
                tooltip: 'Next week',
                onPressed: enabled
                    ? () => onDateSelected(_shift(7))
                    : null,
                icon: const Icon(Icons.chevron_right_rounded),
              ),
            ],
          ),

          AppSpacing.vertical12,

          Row(
            children: List.generate(7, (index) {
              final date = DateTime(
                start.year,
                start.month,
                start.day + index,
              );

              final selected = DateUtils.isSameDay(
                date,
                selectedDate,
              );

              final isToday = DateUtils.isSameDay(
                date,
                today,
              );

              final foreground = selected
                  ? colors.onPrimary
                  : colors.onSurface;

              return Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 2,
                  ),
                  child: Semantics(
                    selected: selected,
                    button: true,
                    label: localizations.formatFullDate(date),

                    child: InkWell(
                      borderRadius: AppRadius.cardRadius,

                      onTap: enabled
                          ? () {
                        onDateSelected(date);
                      }
                          : null,

                      child: AnimatedContainer(
                        duration: AppDurations.normal,
                        curve: Curves.easeOutCubic,

                        padding: const EdgeInsets.symmetric(
                          vertical: 12,
                        ),

                        decoration: BoxDecoration(
                          color: selected
                              ? colors.primary
                              : colors.surfaceContainerHighest,

                          borderRadius: AppRadius.cardRadius,

                          border: Border.all(
                            color: isToday && !selected
                                ? colors.primary
                                : Colors.transparent,
                          ),
                        ),

                        child: Column(
                          children: [
                            Text(
                              localizations.narrowWeekdays[
                              date.weekday % 7],
                              style: context.textTheme.labelSmall
                                  ?.copyWith(
                                color: foreground,
                              ),
                            ),

                            AppSpacing.vertical8,

                            Text(
                              localizations.formatDecimal(
                                date.day,
                              ),
                              style: context.textTheme.titleMedium
                                  ?.copyWith(
                                color: foreground,
                                fontWeight: FontWeight.w700,
                              ),
                            ),

                            AppSpacing.vertical8,

                            AnimatedContainer(
                              duration: AppDurations.fast,

                              width: 5,
                              height: 5,

                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                color: isToday
                                    ? foreground
                                    : Colors.transparent,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              );
            }),
          ),

          AppSpacing.vertical12,

          Row(
            children: [
              Expanded(
                child: Text(
                  localizations.formatFullDate(selectedDate),
                  style: context.textTheme.bodySmall,
                ),
              ),

              TextButton(
                onPressed:
                enabled &&
                    !DateUtils.isSameDay(
                      today,
                      selectedDate,
                    )
                    ? () => onDateSelected(
                  DateUtils.dateOnly(today),
                )
                    : null,

                child: Text(context.l10n.today),
              ),
            ],
          ),
        ],
      ),
    );
  }
}