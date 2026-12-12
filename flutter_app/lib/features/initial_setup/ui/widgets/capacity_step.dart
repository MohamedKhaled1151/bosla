import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import '../../logic/initial_setup_cubit.dart';
import '../../logic/initial_setup_state.dart';

class CapacityStep extends StatelessWidget {
  const CapacityStep({super.key});

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<InitialSetupCubit>();

    return BlocBuilder<InitialSetupCubit, InitialSetupState>(
      builder: (context, state) {
        return Column(
          children: [
            _CapacityCard(
              icon: Icons.schedule_outlined,
              title: 'Daily productive time',
              description: 'How much time can you realistically work?',
              valueLabel:
                  '${(state.productiveMinutes / 60).toStringAsFixed(1)} hours',
              value: state.productiveMinutes.toDouble(),
              min: 60,
              max: 720,
              divisions: 22,
              onChanged: (value) {
                cubit.updateProductiveMinutes(value.round());
              },
            ),

            SizedBox(height: 18.h),

            _CapacityCard(
              icon: Icons.center_focus_strong,
              title: 'Focus duration',
              description: 'Your preferred uninterrupted work session.',
              valueLabel: '${state.focusMinutes} min',
              value: state.focusMinutes.toDouble(),
              min: 15,
              max: 120,
              divisions: 21,
              onChanged: (value) {
                cubit.updateFocusMinutes(value.round());
              },
            ),

            SizedBox(height: 18.h),

            _CapacityCard(
              icon: Icons.coffee_outlined,
              title: 'Break duration',
              description: 'Recovery time between focus sessions.',
              valueLabel: '${state.breakMinutes} min',
              value: state.breakMinutes.toDouble(),
              min: 0,
              max: 30,
              divisions: 6,
              onChanged: (value) {
                cubit.updateBreakMinutes(value.round());
              },
            ),

            SizedBox(height: 18.h),

            _CapacityCard(
              icon: Icons.more_time,
              title: 'Planning buffer',
              description: 'Extra time for unexpected changes.',
              valueLabel: '${state.bufferMinutes} min',
              value: state.bufferMinutes.toDouble(),
              min: 0,
              max: 120,
              divisions: 12,
              onChanged: (value) {
                cubit.updateBufferMinutes(value.round());
              },
            ),
          ],
        );
      },
    );
  }
}

class _CapacityCard extends StatelessWidget {
  const _CapacityCard({
    required this.icon,
    required this.title,
    required this.description,
    required this.valueLabel,
    required this.value,
    required this.min,
    required this.max,
    required this.divisions,
    required this.onChanged,
  });

  final IconData icon;
  final String title;
  final String description;
  final String valueLabel;

  final double value;
  final double min;
  final double max;

  final int divisions;
  final ValueChanged<double> onChanged;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    return Container(
      padding: EdgeInsets.all(18.w),
      decoration: BoxDecoration(
        color: colors.surfaceContainer,
        borderRadius: BorderRadius.circular(18.r),
        border: Border.all(color: colors.outlineVariant),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, color: colors.primary),

              SizedBox(width: 10.w),

              Expanded(child: Text(title, style: theme.textTheme.titleSmall)),
            ],
          ),

          SizedBox(height: 12.h),

          Text(
            valueLabel,
            style: theme.textTheme.headlineSmall?.copyWith(
              color: colors.primary,
              fontWeight: FontWeight.bold,
            ),
          ),

          Slider(
            value: value,
            min: min,
            max: max,
            divisions: divisions,
            onChanged: onChanged,
          ),

          Text(description, style: theme.textTheme.bodySmall),
        ],
      ),
    );
  }
}
