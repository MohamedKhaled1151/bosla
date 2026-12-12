import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/themes/app_colors.dart';
import '../../../../core/themes/app_spacing.dart';

import '../../../../core/utils/extensions/context_extensions.dart';

import '../../../../core/widgets/buttons/primary_button.dart';
import '../../../../core/widgets/buttons/secondary_button.dart';
import '../../../../core/widgets/cards/app_card.dart';
import '../../../../core/widgets/layout/app_scaffold.dart';
import '../../../../core/widgets/layout/app_header.dart';
import '../../../../core/widgets/layout/section_header.dart';
import '../../../../core/widgets/feedback/app_dialog.dart';
import '../../../../core/widgets/feedback/app_snackbar.dart';
import '../../../../core/widgets/states/loading_state_widget.dart';
import '../../../../core/widgets/states/error_state_widget.dart';

import '../../logic/ai_insights_cubit.dart';

class AiInsightsScreen extends StatelessWidget {
  const AiInsightsScreen({super.key});

  List<Map<String, dynamic>> _records(Object? value) {
    if (value is List) {
      return value.expand(_records).toList();
    }

    if (value is Map) {
      final map = Map<String, dynamic>.from(value);

      for (final key in [
        'recommendations',
        'insights',
        'history',
        'items',
        'data',
      ]) {
        if (map[key] is List || map[key] is Map) {
          return _records(map[key]);
        }
      }

      return [map];
    }

    if (value is String && value.trim().isNotEmpty) {
      return [
        {'message': value},
      ];
    }

    return [];
  }

  String _message(Map<String, dynamic> item) {
    final messages = <String>{};

    for (final key in [
      'message',
      'description',
      'summary',
      'recommendation',
      'insight',
      'reason',
    ]) {
      final value = item[key];

      if (value is String && value.trim().isNotEmpty) {
        messages.add(value.trim());
      }
    }

    return messages.join('\n\n');
  }

  Future<void> _analyze(BuildContext context) async {
    final success = await context
        .read<AiInsightsCubit>()
        .analyzeLastSevenDays();

    if (!context.mounted || !success) return;

    AppSnackBar.success(context, 'Behavior analysis completed.');
  }

  Future<void> _respond(BuildContext context, String id, bool accepted) async {
    final success = await context
        .read<AiInsightsCubit>()
        .respondToRecommendation(id: id, accepted: accepted);

    if (!context.mounted || !success) return;

    AppSnackBar.success(
      context,
      accepted ? 'Recommendation accepted.' : 'Recommendation rejected.',
    );
  }

  Future<void> _apply(BuildContext context, String id) async {
    final confirmed = await AppDialog.confirm(
      context,
      title: 'Apply recommendation?',
      message: 'This may update your saved planning data.',
      confirmText: 'Apply',
      cancelText: context.l10n.cancel,
    );

    if (!context.mounted || !confirmed) return;

    final success = await context.read<AiInsightsCubit>().applyRecommendation(
      id,
    );

    if (!context.mounted || !success) return;

    AppSnackBar.success(context, 'Recommendation applied.');
  }

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<AiInsightsCubit>();

    return BlocBuilder<AiInsightsCubit, AiInsightsState>(
      builder: (context, state) {
        final insights = _records(state.insights);

        final recommendations = _records(state.recommendations);

        final history = _records(state.history);

        return AppScaffold(
          appBar: AppBar(title: const Text('AI Insights')),
          body: state.isLoading
              ? const LoadingStateWidget()
              : state.error != null &&
                    state.insights == null &&
                    state.recommendations == null
              ? ErrorStateWidget(message: state.error!, onRetry: cubit.load)
              : RefreshIndicator(
                  onRefresh: cubit.load,
                  child: ListView(
                    physics: const AlwaysScrollableScrollPhysics(),

                    children: [
                      const AppHeader(
                        title: 'Understand Your Reality',
                        subtitle: 'Build better plans from your time data.',
                      ),

                      AppSpacing.vertical24,

                      AppCard(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,

                          children: [
                            const Icon(
                              Icons.auto_awesome,
                              color: AppColors.aiPrimary,
                            ),

                            AppSpacing.vertical16,

                            Text(
                              'Behavior Analysis',
                              style: context.textTheme.titleLarge,
                            ),

                            AppSpacing.vertical8,

                            Text(
                              'Analyze your activity and planning '
                              'data from the last seven days.',

                              style: context.textTheme.bodyMedium,
                            ),

                            AppSpacing.vertical24,

                            PrimaryButton(
                              text: 'Analyze My Time',
                              icon: Icons.insights_outlined,
                              isLoading: state.isAnalyzing,
                              onPressed: state.isBusy
                                  ? null
                                  : () => _analyze(context),
                            ),
                          ],
                        ),
                      ),

                      if (state.error != null) ...[
                        AppSpacing.vertical16,

                        Text(
                          state.error!,
                          style: TextStyle(color: context.colorScheme.error),
                        ),
                      ],

                      AppSpacing.vertical24,

                      const SectionHeader(title: 'Your Insights'),

                      AppSpacing.vertical16,

                      if (insights.isEmpty)
                        AppCard(child: Text(context.l10n.noData)),

                      ...insights.map(
                        (item) =>
                            _buildCard(context, item, Icons.insights_outlined),
                      ),

                      AppSpacing.vertical24,

                      const SectionHeader(title: 'Recommendations'),

                      AppSpacing.vertical16,

                      if (recommendations.isEmpty)
                        AppCard(child: Text(context.l10n.noData)),

                      ...recommendations.map(
                        (item) =>
                            _recommendationCard(context, item, state.isBusy),
                      ),

                      AppSpacing.vertical24,

                      const SectionHeader(title: 'Analysis History'),

                      AppSpacing.vertical16,

                      if (history.isEmpty)
                        AppCard(child: Text(context.l10n.noData)),

                      ...history.map(
                        (item) => _buildCard(context, item, Icons.history),
                      ),
                    ],
                  ),
                ),
        );
      },
    );
  }

  Widget _buildCard(
    BuildContext context,
    Map<String, dynamic> item,
    IconData icon,
  ) {
    final message = _message(item);

    return Padding(
      padding: const EdgeInsets.only(bottom: 12),

      child: AppCard(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,

          children: [
            Icon(icon, color: AppColors.aiPrimary),

            AppSpacing.horizontal12,

            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,

                children: [
                  if (item['title'] != null)
                    Text(
                      item['title'].toString(),
                      style: context.textTheme.titleMedium,
                    ),

                  if (message.isNotEmpty) ...[
                    AppSpacing.vertical8,
                    Text(message),
                  ],

                  if (message.isEmpty && item['title'] == null)
                    const Text(
                      'Analysis record available. '
                      'Detailed format requires server mapping.',
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _recommendationCard(
    BuildContext context,
    Map<String, dynamic> item,
    bool busy,
  ) {
    final id = item['id']?.toString() ?? item['recommendation_id']?.toString();

    final status = item['status']?.toString();

    final message = _message(item);

    return Column(
      children: [
        AppCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,

            children: [
              const Icon(Icons.lightbulb_outline, color: AppColors.aiPrimary),

              AppSpacing.vertical12,

              Text(
                item['title']?.toString() ?? 'Recommendation',

                style: context.textTheme.titleMedium,
              ),

              if (message.isNotEmpty) ...[AppSpacing.vertical8, Text(message)],

              if (status != null) ...[
                AppSpacing.vertical8,

                Text('Status: $status', style: context.textTheme.bodySmall),
              ],

              if (id != null && status == 'pending') ...[
                AppSpacing.vertical16,

                Row(
                  children: [
                    Expanded(
                      child: PrimaryButton(
                        text: 'Accept',
                        onPressed: busy
                            ? null
                            : () => _respond(context, id, true),
                      ),
                    ),

                    AppSpacing.horizontal12,

                    Expanded(
                      child: SecondaryButton(
                        text: 'Reject',
                        onPressed: busy
                            ? null
                            : () => _respond(context, id, false),
                      ),
                    ),
                  ],
                ),
              ],

              if (id != null &&
                  status == 'accepted' &&
                  item['applied_at'] == null &&
                  item['is_applied'] != true) ...[
                AppSpacing.vertical16,

                PrimaryButton(
                  text: 'Apply Recommendation',
                  icon: Icons.auto_awesome,
                  onPressed: busy ? null : () => _apply(context, id),
                ),
              ],
            ],
          ),
        ),

        AppSpacing.vertical12,
      ],
    );
  }
}
