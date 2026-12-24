import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/data/models/studio/studio_project_model.dart';
import '../../../../core/data/models/studio/studio_project_request.dart';

import '../../../../core/themes/app_spacing.dart';
import '../../../../core/utils/extensions/context_extensions.dart';

import '../../../../core/widgets/buttons/primary_button.dart';
import '../../../../core/widgets/cards/app_card.dart';
import '../../../../core/widgets/inputs/app_text_field.dart';

import '../../logic/studio_cubit.dart';
import '../../logic/studio_state.dart';
import '../../utils/studio_formatter.dart';

class StudioProjectEditorScreen extends StatefulWidget {
  const StudioProjectEditorScreen({
    super.key,
    this.project,
  });

  final StudioProjectModel? project;

  @override
  State<StudioProjectEditorScreen> createState() =>
      _StudioProjectEditorScreenState();
}

class _StudioProjectEditorScreenState
    extends State<StudioProjectEditorScreen> {
  final _formKey = GlobalKey<FormState>();

  late final TextEditingController _name;
  late final TextEditingController _client;
  late final TextEditingController _rate;

  String? _activityId;

  String _currency = 'EGP';

  String _billingType = 'hourly';

  bool get _editing => widget.project != null;

  @override
  void initState() {
    super.initState();

    final project = widget.project;

    _name = TextEditingController(
      text: project?.name ?? '',
    );

    _client = TextEditingController(
      text: project?.clientName ?? '',
    );

    _rate = TextEditingController(
      text: project == null
          ? ''
          : StudioFormatter.editableAmount(
        project.rateMinor,
      ),
    );

    _activityId = project?.activityId;

    _currency = project?.currency ?? 'EGP';

    _billingType = project?.billingType ?? 'hourly';
  }

  @override
  void dispose() {
    _name.dispose();
    _client.dispose();
    _rate.dispose();

    super.dispose();
  }

  Future<void> _submit() async {
    if (!(_formKey.currentState?.validate() ?? false)) {
      return;
    }

    context.hideKeyboard();

    final cubit = context.read<StudioCubit>();

    if (cubit.state.isSaving) return;

    bool saved;

    if (_editing) {
      saved = await cubit.updateDetails(
        id: widget.project!.id,
        name: _name.text.trim(),
        clientName: _client.text.trim(),
      );
    } else {
      final activityId = _activityId;

      final rate = StudioFormatter.parseMinor(
        _rate.text,
      );

      final available = cubit.state.availableActivities.any(
            (activity) => activity.id == activityId,
      );

      if (activityId == null ||
          !available ||
          rate == null ||
          rate <= 0) {
        context.showSnackBar(
          context.l10n.studioSaveError,
        );

        return;
      }

      saved = await cubit.createProject(
        StudioProjectRequest(
          name: _name.text.trim(),
          clientName: _client.text.trim(),
          activityId: activityId,
          billingType: _billingType,
          currency: _currency,
          rateMinor: rate,
        ),
      );
    }

    if (!mounted) return;

    if (saved) {
      Navigator.of(context).pop(true);

      return;
    }

    context.showSnackBar(
      cubit.state.failure == StudioFailure.conflict
          ? context.l10n.studioActivityConflict
          : context.l10n.studioSaveError,
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;

    final ar =
        Localizations.localeOf(context).languageCode == 'ar';

    return BlocBuilder<StudioCubit, StudioState>(
      builder: (context, state) {
        final activities = {
          for (final activity in state.availableActivities)
            activity.id: activity,
        };

        final selectedActivity =
        activities.containsKey(_activityId)
            ? _activityId
            : null;

        final busy = state.isSaving || state.isLoading;

        return Scaffold(
          appBar: AppBar(
            title: Text(
              _editing
                  ? l10n.studioEditProject
                  : l10n.studioNewProject,
            ),
          ),

          body: SafeArea(
            child: Form(
              key: _formKey,

              child: ListView(
                padding: AppSpacing.screenPadding,

                children: [
                  AppCard(
                    child: Column(
                      crossAxisAlignment:
                      CrossAxisAlignment.start,

                      children: [
                        Text(
                          l10n.studioProjectDetails,
                          style: context.textTheme.titleMedium,
                        ),

                        AppSpacing.vertical16,

                        AppTextField(
                          controller: _name,
                          enabled: !busy,
                          label: l10n.studioProjectName,

                          validator: (value) {
                            final text = value?.trim() ?? '';

                            if (text.isEmpty ||
                                text.length > 150) {
                              return l10n.studioRequired;
                            }

                            return null;
                          },
                        ),

                        AppSpacing.vertical16,

                        AppTextField(
                          controller: _client,
                          enabled: !busy,
                          label: l10n.studioClientName,

                          validator: (value) {
                            final text = value?.trim() ?? '';

                            if (text.isEmpty ||
                                text.length > 150) {
                              return l10n.studioRequired;
                            }

                            return null;
                          },
                        ),

                        AppSpacing.vertical16,

                        if (!_editing) ...[
                          DropdownButtonFormField<String>(
                            key: ValueKey(
                              'activity-$selectedActivity',
                            ),

                            initialValue: selectedActivity,

                            isExpanded: true,

                            decoration: InputDecoration(
                              labelText:
                              l10n.studioLinkedActivity,

                              prefixIcon: const Icon(
                                Icons.bolt_outlined,
                              ),
                            ),

                            items: activities.values.map(
                                  (activity) {
                                return DropdownMenuItem<String>(
                                  value: activity.id,

                                  child: Text(
                                    activity.name,
                                    overflow:
                                    TextOverflow.ellipsis,
                                  ),
                                );
                              },
                            ).toList(),

                            onChanged: busy
                                ? null
                                : (value) {
                              setState(() {
                                _activityId = value;
                              });
                            },

                            validator: (value) {
                              if (value == null ||
                                  !activities.containsKey(value)) {
                                return l10n.studioRequired;
                              }

                              return null;
                            },
                          ),

                          AppSpacing.vertical8,

                          Text(
                            ar
                                ? 'اختر النشاط الأساسي للمشروع. '
                                'يتم تسجيل الوقت من المشروع أو مهامه.'
                                : 'Choose the main activity for this project. '
                                'Track time from the project or its tasks.',
                            style: context.textTheme.bodySmall,
                          ),
                        ] else
                          Text(
                            '${l10n.studioLinkedActivity}: '
                                '${widget.project!.activityName}',
                          ),
                      ],
                    ),
                  ),

                  AppSpacing.vertical16,

                  AppCard(
                    child: Column(
                      crossAxisAlignment:
                      CrossAxisAlignment.start,

                      children: [
                        Text(
                          l10n.studioBilling,
                          style: context.textTheme.titleMedium,
                        ),

                        AppSpacing.vertical16,

                        DropdownButtonFormField<String>(
                          initialValue: _billingType,

                          decoration: InputDecoration(
                            labelText: l10n.studioBilling,
                          ),

                          items: [
                            DropdownMenuItem(
                              value: 'hourly',
                              child: Text(l10n.studioHourly),
                            ),

                            DropdownMenuItem(
                              value: 'fixed',
                              child: Text(l10n.studioFixed),
                            ),
                          ],

                          onChanged: busy || _editing
                              ? null
                              : (value) {
                            if (value == null) return;

                            setState(() {
                              _billingType = value;
                            });
                          },
                        ),

                        AppSpacing.vertical16,

                        DropdownButtonFormField<String>(
                          initialValue: _currency,

                          decoration: InputDecoration(
                            labelText: l10n.studioCurrency,
                          ),

                          items: const [
                            DropdownMenuItem(
                              value: 'EGP',
                              child: Text('EGP'),
                            ),

                            DropdownMenuItem(
                              value: 'USD',
                              child: Text('USD'),
                            ),

                            DropdownMenuItem(
                              value: 'EUR',
                              child: Text('EUR'),
                            ),

                            DropdownMenuItem(
                              value: 'SAR',
                              child: Text('SAR'),
                            ),

                            DropdownMenuItem(
                              value: 'AED',
                              child: Text('AED'),
                            ),
                          ],

                          onChanged: busy || _editing
                              ? null
                              : (value) {
                            if (value == null) return;

                            setState(() {
                              _currency = value;
                            });
                          },
                        ),

                        AppSpacing.vertical16,

                        AppTextField(
                          controller: _rate,

                          enabled: !busy && !_editing,

                          label: _billingType == 'hourly'
                              ? l10n.studioHourlyRate
                              : l10n.studioFixedPrice,

                          keyboardType:
                          const TextInputType.numberWithOptions(
                            decimal: true,
                          ),

                          validator: (value) {
                            final amount =
                            StudioFormatter.parseMinor(
                              value ?? '',
                            );

                            if (amount == null || amount <= 0) {
                              return l10n.studioInvalidAmount;
                            }

                            return null;
                          },
                        ),

                        if (_editing) ...[
                          AppSpacing.vertical12,

                          Text(
                            l10n.studioLockedPricing,
                            style: context.textTheme.bodySmall,
                          ),
                        ],
                      ],
                    ),
                  ),

                  AppSpacing.vertical24,

                  PrimaryButton(
                    text: l10n.save,

                    icon: Icons.check_rounded,

                    isLoading: state.isSaving,

                    onPressed: busy ? null : _submit,
                  ),

                  AppSpacing.vertical24,
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}