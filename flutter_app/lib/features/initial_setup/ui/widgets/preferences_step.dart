import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import '../../logic/initial_setup_cubit.dart';
import '../../logic/initial_setup_state.dart';

class PreferencesStep extends StatelessWidget {
  const PreferencesStep({super.key});

  static const energyPeriods = {
    'morning': 'Morning',
    'afternoon': 'Afternoon',
    'evening': 'Evening',
    'night': 'Night',
    'flexible': 'Flexible',
  };

  static const timezones = {
    'Africa/Cairo': 'Cairo',
    'Asia/Riyadh': 'Riyadh',
    'Asia/Dubai': 'Dubai',
    'Europe/London': 'London',
    'America/New_York': 'New York',
    'UTC': 'UTC',
  };

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<InitialSetupCubit>();
    final theme = Theme.of(context);

    return BlocBuilder<InitialSetupCubit, InitialSetupState>(
      builder: (context, state) {
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'When are you most productive?',
              style: theme.textTheme.titleMedium,
            ),

            SizedBox(height: 12.h),

            Wrap(
              spacing: 10.w,
              runSpacing: 10.h,
              children: energyPeriods.entries.map((entry) {
                return ChoiceChip(
                  label: Text(entry.value),
                  selected: state.energyPeriod == entry.key,
                  onSelected: state.isLoading
                      ? null
                      : (_) {
                          cubit.updateEnergyPeriod(entry.key);
                        },
                );
              }).toList(),
            ),

            SizedBox(height: 28.h),

            Text('Your timezone', style: theme.textTheme.titleSmall),

            SizedBox(height: 12.h),

            DropdownButtonFormField<String>(
              initialValue: state.timezone,
              isExpanded: true,
              items: timezones.entries.map((entry) {
                return DropdownMenuItem(
                  value: entry.key,
                  child: Text(entry.value),
                );
              }).toList(),
              onChanged: state.isLoading
                  ? null
                  : (value) {
                      if (value != null) {
                        cubit.updateTimezone(value);
                      }
                    },
              decoration: const InputDecoration(prefixIcon: Icon(Icons.public)),
            ),

            SizedBox(height: 28.h),

            _PreferenceTile(
              icon: Icons.auto_awesome_outlined,
              title: 'AI planning',
              description: 'Generate plans based on your goals and capacity.',
              value: state.aiPlanningEnabled,
              onChanged: state.isLoading ? null : cubit.updateAiPlanning,
            ),

            SizedBox(height: 14.h),

            _PreferenceTile(
              icon: Icons.sync_outlined,
              title: 'Automatic adaptation',
              description:
                  'Allow Bosla to adjust your plans as your day changes.',
              value: state.autoAdaptationEnabled,
              onChanged: state.isLoading || !state.aiPlanningEnabled
                  ? null
                  : cubit.updateAutoAdaptation,
            ),

            SizedBox(height: 14.h),

            _PreferenceTile(
              icon: Icons.notifications_none_outlined,
              title: 'Notifications',
              description: 'Set your preference for reminders and alerts.',
              value: state.notificationsEnabled,
              onChanged: state.isLoading ? null : cubit.updateNotifications,
            ),

            SizedBox(height: 24.h),

            Text(
              'You can change these preferences later in Settings.',
              style: theme.textTheme.bodySmall,
            ),
          ],
        );
      },
    );
  }
}

class _PreferenceTile extends StatelessWidget {
  const _PreferenceTile({
    required this.icon,
    required this.title,
    required this.description,
    required this.value,
    required this.onChanged,
  });

  final IconData icon;
  final String title;
  final String description;
  final bool value;
  final ValueChanged<bool>? onChanged;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    return Container(
      decoration: BoxDecoration(
        color: colors.surfaceContainer,
        borderRadius: BorderRadius.circular(16.r),
        border: Border.all(color: colors.outlineVariant),
      ),
      child: SwitchListTile(
        secondary: Icon(icon, color: colors.primary),
        title: Text(title, style: theme.textTheme.titleSmall),
        subtitle: Text(description, style: theme.textTheme.bodySmall),
        value: value,
        onChanged: onChanged,
      ),
    );
  }
}
