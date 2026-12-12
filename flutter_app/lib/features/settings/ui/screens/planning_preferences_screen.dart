import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/themes/app_spacing.dart';
import '../../../../core/data/models/settings/settings_model.dart';

import '../../../../core/utils/extensions/context_extensions.dart';

import '../../../../core/widgets/buttons/primary_button.dart';
import '../../../../core/widgets/cards/app_card.dart';
import '../../../../core/widgets/layout/app_scaffold.dart';
import '../../../../core/widgets/layout/section_header.dart';
import '../../../../core/widgets/feedback/app_snackbar.dart';

import '../../logic/settings_cubit.dart';
import '../../logic/settings_state.dart';

class PlanningPreferencesScreen extends StatefulWidget {
  const PlanningPreferencesScreen({super.key, required this.settings});

  final SettingsModel settings;

  @override
  State<PlanningPreferencesScreen> createState() =>
      _PlanningPreferencesScreenState();
}

class _PlanningPreferencesScreenState extends State<PlanningPreferencesScreen> {
  late SettingsModel _draft;

  @override
  void initState() {
    super.initState();

    _draft = widget.settings;
  }

  Future<void> _save() async {
    final success = await context.read<SettingsCubit>().savePlanningPreferences(
      _draft,
    );

    if (!mounted || !success) return;

    AppSnackBar.success(context, 'Planning preferences updated.');

    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<SettingsCubit, SettingsState>(
      builder: (context, state) {
        final enabled = !state.isBusy;

        return AppScaffold(
          appBar: AppBar(title: const Text('Planning Preferences')),

          body: ListView(
            children: [
              const SectionHeader(title: 'Your Daily Capacity'),

              AppSpacing.vertical16,

              AppCard(
                child: Column(
                  children: [
                    _numberField(
                      title: 'Productive time',
                      value: _draft.dailyProductiveMinutes,
                      min: 0,
                      max: 1440,
                      enabled: enabled,

                      onChanged: (value) {
                        setState(() {
                          _draft = _draft.copyWith(
                            dailyProductiveMinutes: value,
                          );
                        });
                      },
                    ),

                    AppSpacing.vertical16,

                    _numberField(
                      title: 'Focus duration',
                      value: _draft.preferredFocusMinutes,
                      min: 1,
                      max: 1440,
                      enabled: enabled,

                      onChanged: (value) {
                        setState(() {
                          _draft = _draft.copyWith(
                            preferredFocusMinutes: value,
                          );
                        });
                      },
                    ),

                    AppSpacing.vertical16,

                    _numberField(
                      title: 'Break duration',
                      value: _draft.preferredBreakMinutes,
                      min: 0,
                      max: 1440,
                      enabled: enabled,

                      onChanged: (value) {
                        setState(() {
                          _draft = _draft.copyWith(
                            preferredBreakMinutes: value,
                          );
                        });
                      },
                    ),

                    AppSpacing.vertical16,

                    _numberField(
                      title: 'Planning buffer',
                      value: _draft.planningBufferMinutes,
                      min: 0,
                      max: 1440,
                      enabled: enabled,

                      onChanged: (value) {
                        setState(() {
                          _draft = _draft.copyWith(
                            planningBufferMinutes: value,
                          );
                        });
                      },
                    ),
                  ],
                ),
              ),

              AppSpacing.vertical24,

              const SectionHeader(title: 'Energy Preferences'),

              AppSpacing.vertical16,

              DropdownButtonFormField<String>(
                initialValue: _draft.preferredEnergyPeriod,

                decoration: const InputDecoration(
                  labelText: 'Best energy period',
                ),

                items: const [
                  DropdownMenuItem(value: 'morning', child: Text('Morning')),
                  DropdownMenuItem(
                    value: 'afternoon',
                    child: Text('Afternoon'),
                  ),
                  DropdownMenuItem(value: 'evening', child: Text('Evening')),
                  DropdownMenuItem(value: 'night', child: Text('Night')),
                  DropdownMenuItem(value: 'flexible', child: Text('Flexible')),
                ],

                onChanged: enabled
                    ? (value) {
                        if (value == null) return;

                        setState(() {
                          _draft = _draft.copyWith(
                            preferredEnergyPeriod: value,
                          );
                        });
                      }
                    : null,
              ),

              AppSpacing.vertical24,

              const SectionHeader(title: 'AI Intelligence'),

              AppSpacing.vertical16,

              AppCard(
                padding: EdgeInsets.zero,

                child: Column(
                  children: [
                    SwitchListTile(
                      title: const Text('AI Planning'),

                      value: _draft.aiPlanningEnabled,

                      onChanged: enabled
                          ? (value) {
                              setState(() {
                                _draft = _draft.copyWith(
                                  aiPlanningEnabled: value,

                                  autoAdaptationEnabled: value
                                      ? _draft.autoAdaptationEnabled
                                      : false,
                                );
                              });
                            }
                          : null,
                    ),

                    const Divider(),

                    SwitchListTile(
                      title: const Text('Auto Adaptation'),

                      value: _draft.autoAdaptationEnabled,

                      onChanged: enabled && _draft.aiPlanningEnabled
                          ? (value) {
                              setState(() {
                                _draft = _draft.copyWith(
                                  autoAdaptationEnabled: value,
                                );
                              });
                            }
                          : null,
                    ),
                  ],
                ),
              ),

              if (state.errorMessage != null) ...[
                AppSpacing.vertical16,

                Text(
                  state.errorMessage!,
                  style: context.textTheme.bodyMedium?.copyWith(
                    color: context.colorScheme.error,
                  ),
                ),
              ],

              AppSpacing.vertical32,

              PrimaryButton(
                text: 'Save Preferences',
                isLoading: state.isSaving,
                onPressed: enabled ? _save : null,
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _numberField({
    required String title,
    required int value,
    required int min,
    required int max,
    required bool enabled,
    required ValueChanged<int> onChanged,
  }) {
    return Row(
      children: [
        Expanded(child: Text(title, style: context.textTheme.bodyLarge)),

        IconButton(
          onPressed: enabled && value > min
              ? () => onChanged((value - 5).clamp(min, max).toInt())
              : null,

          icon: const Icon(Icons.remove_circle_outline),
        ),

        Text('$value min'),

        IconButton(
          onPressed: enabled && value < max
              ? () => onChanged((value + 5).clamp(min, max).toInt())
              : null,

          icon: const Icon(Icons.add_circle_outline),
        ),
      ],
    );
  }
}
