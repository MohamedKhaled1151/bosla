import 'package:flutter/material.dart';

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

  Future<void> _pickDate(BuildContext context) async {
    final date = await showDatePicker(
      context: context,
      initialDate: selectedDate,
      firstDate: DateTime(2020),
      lastDate: DateTime(2100),
    );

    if (date != null) {
      onDateSelected(date);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    final start = DateTime(
      selectedDate.year,
      selectedDate.month,
      selectedDate.day - selectedDate.weekday + 1,
    );

    return Column(
      children: [
        Row(
          children: [
            IconButton(
              onPressed: enabled
                  ? () => onDateSelected(
                      DateTime(
                        selectedDate.year,
                        selectedDate.month,
                        selectedDate.day - 7,
                      ),
                    )
                  : null,
              icon: const Icon(Icons.chevron_left),
            ),

            Expanded(
              child: TextButton.icon(
                onPressed: enabled ? () => _pickDate(context) : null,

                icon: const Icon(Icons.calendar_month_outlined),

                label: Text(
                  MaterialLocalizations.of(
                    context,
                  ).formatMonthYear(selectedDate),
                ),
              ),
            ),

            IconButton(
              onPressed: enabled
                  ? () => onDateSelected(
                      DateTime(
                        selectedDate.year,
                        selectedDate.month,
                        selectedDate.day + 7,
                      ),
                    )
                  : null,
              icon: const Icon(Icons.chevron_right),
            ),
          ],
        ),

        const SizedBox(height: 12),

        Row(
          children: List.generate(7, (index) {
            final date = DateTime(start.year, start.month, start.day + index);

            final selected = DateUtils.isSameDay(selectedDate, date);

            const labels = ['M', 'T', 'W', 'T', 'F', 'S', 'S'];

            return Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 2),

                child: InkWell(
                  onTap: enabled ? () => onDateSelected(date) : null,

                  borderRadius: BorderRadius.circular(16),

                  child: Container(
                    padding: const EdgeInsets.symmetric(vertical: 14),

                    decoration: BoxDecoration(
                      color: selected
                          ? theme.colorScheme.primary
                          : theme.colorScheme.surfaceContainerHighest,

                      borderRadius: BorderRadius.circular(16),
                    ),

                    child: Column(
                      children: [
                        Text(
                          labels[index],

                          style: TextStyle(
                            color: selected
                                ? theme.colorScheme.onPrimary
                                : theme.colorScheme.onSurface,
                          ),
                        ),

                        const SizedBox(height: 8),

                        Text(
                          '${date.day}',

                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            color: selected
                                ? theme.colorScheme.onPrimary
                                : theme.colorScheme.onSurface,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            );
          }),
        ),
      ],
    );
  }
}
