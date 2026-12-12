import 'package:flutter/material.dart';

import '../../../../core/data/models/planner/plan_item_model.dart';
import '../../../../core/themes/app_spacing.dart';
import '../../../../core/utils/extensions/context_extensions.dart';

import '../../../../core/widgets/cards/app_card.dart';
import '../../../../core/widgets/states/empty_state_widget.dart';

class PlanTimeline extends StatelessWidget {
  const PlanTimeline({
    super.key,
    required this.items,
    required this.isBusy,
    required this.showDates,
    required this.onEdit,
    required this.onDelete,
    required this.onStatusChanged,
    this.onStartFocus,
  });

  final List<PlanItemModel> items;

  final bool isBusy;
  final bool showDates;

  final ValueChanged<PlanItemModel> onEdit;
  final ValueChanged<PlanItemModel> onDelete;
  final ValueChanged<PlanItemModel>? onStartFocus;

  final void Function(PlanItemModel item, String status) onStatusChanged;

  IconData _icon(String type) {
    return switch (type) {
      'task' => Icons.task_alt,
      'event' => Icons.event_outlined,
      'break' => Icons.coffee_outlined,
      _ => Icons.bolt_outlined,
    };
  }

  bool _canFocus(PlanItemModel item) {
    return !item.isCompleted &&
        !item.isCancelled &&
        !item.isSkipped &&
        (item.itemType == 'activity' || item.itemType == 'task');
  }

  @override
  Widget build(BuildContext context) {
    final localizations = MaterialLocalizations.of(context);

    if (items.isEmpty) {
      return const EmptyStateWidget(
        title: 'Your timeline is empty',
        description: 'Add a time block to start planning.',
        icon: Icons.event_available,
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,

      children: [
        for (var i = 0; i < items.length; i++) ...[
          if (showDates &&
              (i == 0 ||
                  !DateUtils.isSameDay(
                    items[i - 1].scheduledStart,
                    items[i].scheduledStart,
                  ))) ...[
            AppSpacing.vertical16,

            Text(
              localizations.formatFullDate(items[i].scheduledStart),
              style: context.textTheme.titleMedium,
            ),

            AppSpacing.vertical12,
          ],

          Row(
            crossAxisAlignment: CrossAxisAlignment.start,

            children: [
              SizedBox(
                width: 58,

                child: Column(
                  children: [
                    Text(
                      localizations.formatTimeOfDay(
                        TimeOfDay.fromDateTime(items[i].scheduledStart),
                      ),
                      textAlign: TextAlign.center,
                      style: context.textTheme.labelSmall,
                    ),

                    AppSpacing.vertical8,

                    Icon(
                      Icons.circle,
                      size: 10,
                      color: context.colorScheme.primary,
                    ),

                    Container(
                      width: 2,
                      height: 64,
                      color: context.colorScheme.outlineVariant,
                    ),
                  ],
                ),
              ),

              AppSpacing.horizontal8,

              Expanded(
                child: AppCard(
                  padding: EdgeInsets.zero,

                  child: Column(
                    children: [
                      ListTile(
                        onTap: isBusy ? null : () => onEdit(items[i]),

                        leading: Icon(
                          items[i].isCompleted
                              ? Icons.check_circle
                              : _icon(items[i].itemType),

                          color: context.colorScheme.primary,
                        ),

                        title: Text(
                          items[i].title,

                          style: context.textTheme.titleSmall?.copyWith(
                            decoration: items[i].isCompleted
                                ? TextDecoration.lineThrough
                                : null,
                          ),
                        ),

                        subtitle: Text(
                          '${items[i].durationMinutes} min'
                          ' · ${items[i].status}'
                          '${items[i].isFixed ? ' · Fixed' : ''}',
                        ),

                        trailing: PopupMenuButton<String>(
                          enabled: !isBusy,

                          onSelected: (value) {
                            switch (value) {
                              case 'edit':
                                onEdit(items[i]);
                                break;

                              case 'delete':
                                onDelete(items[i]);
                                break;

                              default:
                                onStatusChanged(items[i], value);
                            }
                          },

                          itemBuilder: (_) => [
                            PopupMenuItem(
                              value: 'edit',
                              child: Text(context.l10n.edit),
                            ),

                            const PopupMenuItem(
                              value: 'scheduled',
                              child: Text('Scheduled'),
                            ),

                            const PopupMenuItem(
                              value: 'in_progress',
                              child: Text('In progress'),
                            ),

                            PopupMenuItem(
                              value: 'completed',
                              child: Text(context.l10n.done),
                            ),

                            const PopupMenuItem(
                              value: 'skipped',
                              child: Text('Skip'),
                            ),

                            PopupMenuItem(
                              value: 'cancelled',
                              child: Text(context.l10n.cancel),
                            ),

                            PopupMenuItem(
                              value: 'delete',
                              child: Text(context.l10n.delete),
                            ),
                          ],
                        ),
                      ),

                      if (_canFocus(items[i]) && onStartFocus != null) ...[
                        const Divider(),

                        TextButton.icon(
                          onPressed: isBusy
                              ? null
                              : () => onStartFocus!(items[i]),

                          icon: const Icon(Icons.play_circle_outline),

                          label: Text(context.l10n.startFocus),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ],
          ),

          AppSpacing.vertical12,
        ],
      ],
    );
  }
}
