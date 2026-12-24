import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/data/models/planner/plan_model.dart';
import '../../../../core/data/models/planner/plan_request.dart';

import '../../../../core/themes/app_spacing.dart';

import '../../../../core/widgets/buttons/primary_button.dart';
import '../../../../core/widgets/cards/app_card.dart';

import '../../logic/planner_cubit.dart';
import '../../logic/planner_state.dart';

class PlanEditorScreen extends StatefulWidget {
  const PlanEditorScreen({
    super.key,
    this.plan,
  });

  final PlanModel? plan;

  @override
  State<PlanEditorScreen> createState() =>
      _PlanEditorScreenState();
}

class _PlanEditorScreenState
    extends State<PlanEditorScreen> {
  final _formKey = GlobalKey<FormState>();

  late final TextEditingController _title;

  late final TextEditingController _description;

  late String _planType;

  late String _timezone;

  late DateTime _startDate;

  DateTime? _customEnd;

  bool get _editing => widget.plan != null;

  DateTime get _endDate {
    if (_editing) {
      return widget.plan!.endDate;
    }

    return switch (_planType) {
      'weekly' => DateTime(
        _startDate.year,
        _startDate.month,
        _startDate.day + 6,
      ),

      'monthly' => DateTime(
        _startDate.year,
        _startDate.month + 1,
        0,
      ),

      'custom' => _customEnd ?? _startDate,

      _ => _startDate,
    };
  }

  @override
  void initState() {
    super.initState();

    final state = context.read<PlannerCubit>().state;

    _title = TextEditingController(
      text: widget.plan?.title ?? '',
    );

    _description = TextEditingController(
      text: widget.plan?.description ?? '',
    );

    _planType =
        widget.plan?.planType ?? state.viewMode;

    _timezone =
        widget.plan?.timezone ?? 'Africa/Cairo';

    _startDate = DateUtils.dateOnly(
      widget.plan?.startDate ?? state.selectedDate,
    );

    _customEnd = widget.plan?.endDate;

    if (!_editing && _planType == 'monthly') {
      _startDate = DateTime(
        _startDate.year,
        _startDate.month,
      );
    }
  }

  @override
  void dispose() {
    _title.dispose();
    _description.dispose();

    super.dispose();
  }

  Future<void> _pickStart() async {
    final date = await showDatePicker(
      context: context,

      initialDate: _startDate,

      firstDate: DateTime(1900),

      lastDate: DateTime(2100, 12, 31),
    );

    if (!mounted || date == null) return;

    setState(() {
      _startDate = _planType == 'monthly'
          ? DateTime(date.year, date.month)
          : date;

      if (_customEnd?.isBefore(_startDate) ?? false) {
        _customEnd = null;
      }
    });
  }

  Future<void> _pickEnd() async {
    final date = await showDatePicker(
      context: context,

      initialDate: _endDate,

      firstDate: _startDate,

      lastDate: DateTime(2100, 12, 31),
    );

    if (!mounted || date == null) return;

    setState(() {
      _customEnd = date;
    });
  }

  Future<void> _save() async {
    if (!(_formKey.currentState?.validate() ?? false)) {
      return;
    }

    final result = await context.read<PlannerCubit>().savePlan(
      id: widget.plan?.id,

      request: PlanRequest(
        title: _title.text.trim(),

        description: _description.text.trim().isEmpty
            ? null
            : _description.text.trim(),

        planType: _planType,

        startDate: _startDate,

        endDate: _endDate,

        timezone: _timezone,
      ),
    );

    if (!mounted || result == null) return;

    Navigator.of(context).pop(result);
  }

  @override
  Widget build(BuildContext context) {
    final ar =
        Localizations.localeOf(context).languageCode == 'ar';

    final localizations = MaterialLocalizations.of(context);

    final theme = Theme.of(context);

    return BlocBuilder<PlannerCubit, PlannerState>(
      builder: (context, state) {
        final busy = state.isBusy;

        return Scaffold(
          appBar: AppBar(
            title: Text(
              _editing
                  ? (ar ? 'تعديل الخطة' : 'Edit plan')
                  : (ar ? 'خطة جديدة' : 'New plan'),
            ),
          ),

          body: SafeArea(
            child: Form(
              key: _formKey,

              child: ListView(
                padding: AppSpacing.screenPadding,

                children: [
                  TextFormField(
                    controller: _title,

                    enabled: !busy,

                    maxLength: 200,

                    decoration: InputDecoration(
                      labelText: ar
                          ? 'اسم الخطة'
                          : 'Plan name',

                      prefixIcon: const Icon(
                        Icons.event_note_rounded,
                      ),
                    ),

                    validator: (value) {
                      if (value == null ||
                          value.trim().isEmpty) {
                        return ar
                            ? 'اكتب اسم الخطة'
                            : 'Enter a plan name';
                      }

                      return null;
                    },
                  ),

                  AppSpacing.vertical16,

                  Text(
                    ar ? 'نوع الخطة' : 'Plan type',

                    style: theme.textTheme.titleMedium,
                  ),

                  AppSpacing.vertical12,

                  PlanPeriodPicker(
                    value: _planType,

                    onChanged: busy || _editing
                        ? null
                        : (value) {
                      setState(() {
                        _planType = value;

                        if (value == 'monthly') {
                          _startDate = DateTime(
                            _startDate.year,
                            _startDate.month,
                          );
                        }
                      });
                    },
                  ),

                  AppSpacing.vertical24,

                  AppCard(
                    child: Column(
                      children: [
                        ListTile(
                          contentPadding: EdgeInsets.zero,

                          leading: const Icon(
                            Icons.calendar_today_outlined,
                          ),

                          title: Text(
                            ar ? 'تاريخ البداية' : 'Start date',
                          ),

                          subtitle: Text(
                            localizations.formatMediumDate(
                              _startDate,
                            ),
                          ),

                          onTap: busy || _editing
                              ? null
                              : _pickStart,
                        ),

                        const Divider(),

                        ListTile(
                          contentPadding: EdgeInsets.zero,

                          leading: const Icon(
                            Icons.event_available_outlined,
                          ),

                          title: Text(
                            ar ? 'تاريخ النهاية' : 'End date',
                          ),

                          subtitle: Text(
                            localizations.formatMediumDate(
                              _endDate,
                            ),
                          ),

                          trailing: _planType == 'custom' &&
                              !_editing
                              ? const Icon(
                            Icons.edit_calendar_outlined,
                          )
                              : null,

                          onTap: busy ||
                              _editing ||
                              _planType != 'custom'
                              ? null
                              : _pickEnd,
                        ),
                      ],
                    ),
                  ),

                  AppSpacing.vertical16,

                  TextFormField(
                    controller: _description,

                    enabled: !busy,

                    maxLines: 3,

                    decoration: InputDecoration(
                      labelText: ar
                          ? 'الوصف (اختياري)'
                          : 'Description (optional)',
                    ),
                  ),

                  AppSpacing.vertical16,

                  DropdownButtonFormField<String>(
                    initialValue: _timezone,

                    isExpanded: true,

                    decoration: InputDecoration(
                      labelText: ar
                          ? 'المنطقة الزمنية'
                          : 'Timezone',
                    ),

                    items: {
                      _timezone,
                      'Africa/Cairo',
                      'Asia/Riyadh',
                      'Asia/Dubai',
                      'Europe/London',
                      'America/New_York',
                      'UTC',
                    }.map(
                          (zone) {
                        return DropdownMenuItem(
                          value: zone,
                          child: Text(zone),
                        );
                      },
                    ).toList(),

                    onChanged: busy || _editing
                        ? null
                        : (value) {
                      if (value == null) return;

                      setState(() {
                        _timezone = value;
                      });
                    },
                  ),

                  if (state.errorMessage != null) ...[
                    AppSpacing.vertical16,

                    Text(
                      state.errorMessage!,

                      style: TextStyle(
                        color: theme.colorScheme.error,
                      ),
                    ),
                  ],

                  AppSpacing.vertical24,

                  PrimaryButton(
                    text: ar ? 'حفظ الخطة' : 'Save plan',

                    icon: Icons.check_rounded,

                    isLoading: state.isSaving,

                    onPressed: busy ? null : _save,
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

class PlanPeriodPicker extends StatelessWidget {
  const PlanPeriodPicker({
    super.key,
    required this.value,
    required this.onChanged,
  });

  final String value;

  final ValueChanged<String>? onChanged;

  @override
  Widget build(BuildContext context) {
    final ar =
        Localizations.localeOf(context).languageCode == 'ar';

    final periods = {
      'daily': ar ? 'يومي' : 'Daily',
      'weekly': ar ? 'أسبوعي' : 'Weekly',
      'monthly': ar ? 'شهري' : 'Monthly',
      'custom': ar ? 'مخصص' : 'Custom',
    };

    return Wrap(
      spacing: 8,
      runSpacing: 8,

      children: periods.entries.map((entry) {
        return ChoiceChip(
          label: Text(entry.value),

          selected: value == entry.key,

          onSelected: onChanged == null
              ? null
              : (_) => onChanged!(entry.key),
        );
      }).toList(),
    );
  }
}