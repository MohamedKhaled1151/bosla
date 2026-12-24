import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/routing/app_routes.dart';
import '../../../../core/themes/app_spacing.dart';
import '../../../../core/utils/extensions/context_extensions.dart';

import '../../../../core/widgets/buttons/primary_button.dart';
import '../../../../core/widgets/cards/app_card.dart';
import '../../../../core/widgets/layout/app_header.dart';
import '../../../../core/widgets/layout/section_header.dart';
import '../../../../core/widgets/states/empty_state_widget.dart';
import '../../../../core/widgets/states/error_state_widget.dart';

import '../../logic/studio_cubit.dart';
import '../../logic/studio_state.dart';

import '../widgets/studio_financial_summary.dart';
import '../widgets/studio_project_card.dart';

import 'studio_project_editor_screen.dart';
import 'studio_project_details_screen.dart';

class StudioScreen extends StatefulWidget {
  const StudioScreen({super.key});

  @override
  State<StudioScreen> createState() => _StudioScreenState();
}

class _StudioScreenState extends State<StudioScreen>
    with WidgetsBindingObserver {
  bool _showArchived = false;

  @override
  void initState() {
    super.initState();

    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);

    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed && mounted) {
      context.read<StudioCubit>().load();
    }
  }

  Future<void> _createProject(StudioState state) async {
    final cubit = context.read<StudioCubit>();

    if (state.availableActivities.isEmpty) {
      final openActivities = await showDialog<bool>(
        context: context,
        builder: (dialogContext) => AlertDialog(
          title: Text(dialogContext.l10n.studioNeedActivity),
          content: Text(dialogContext.l10n.studioCreateActivityHint),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: Text(dialogContext.l10n.cancel),
            ),
            FilledButton(
              onPressed: () => Navigator.of(dialogContext).pop(true),
              child: Text(dialogContext.l10n.activities),
            ),
          ],
        ),
      );

      if (!mounted) return;

      if (openActivities == true) {
        await _openActivities();
      }

      return;
    }

    await Navigator.of(context).push<bool>(
      MaterialPageRoute<bool>(
        builder: (_) => BlocProvider.value(
          value: cubit,
          child: const StudioProjectEditorScreen(),
        ),
      ),
    );
  }

  Future<void> _openActivities() async {
    final cubit = context.read<StudioCubit>();

    await context.push(AppRoutes.activities);

    if (!mounted) return;

    await cubit.load();
  }

  Future<void> _openProject(String id) async {
    final cubit = context.read<StudioCubit>();

    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => BlocProvider.value(
          value: cubit,
          child: StudioProjectDetailsScreen(projectId: id),
        ),
      ),
    );

    if (!mounted) return;

    await cubit.load();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;

    return BlocBuilder<StudioCubit, StudioState>(
      builder: (context, state) {
        final busy = state.isLoading || state.isSaving;

        final visible = _showArchived
            ? state.archivedProjects
            : state.activeProjects;

        return Scaffold(
          appBar: AppBar(
            title: Text(l10n.studioTitle),
            actions: [
              IconButton(
                tooltip: l10n.retry,
                onPressed: busy ? null : context.read<StudioCubit>().load,
                icon: const Icon(Icons.refresh_rounded),
              ),
            ],
          ),

          body: SafeArea(
            child: state.isLoading && state.projects.isEmpty
                ? const Center(child: CircularProgressIndicator())
                : state.failure == StudioFailure.load && state.projects.isEmpty
                ? ErrorStateWidget(
                    title: l10n.studioLoadError,
                    message: l10n.studioLoadError,
                    retryText: l10n.retry,
                    onRetry: context.read<StudioCubit>().load,
                  )
                : RefreshIndicator(
                    onRefresh: context.read<StudioCubit>().load,
                    child: ListView(
                      physics: const AlwaysScrollableScrollPhysics(),
                      padding: AppSpacing.screenPadding,
                      children: [
                        AppHeader(
                          title: l10n.studioWorkspace,
                          subtitle: l10n.studioSubtitle,
                        ),

                        AppSpacing.vertical24,

                        if (state.isLoading) const LinearProgressIndicator(),

                        if (state.failure == StudioFailure.load) ...[
                          Text(
                            l10n.studioLoadError,
                            style: TextStyle(color: context.colorScheme.error),
                          ),

                          AppSpacing.vertical12,
                        ],

                        StudioFinancialSummary(projects: state.projects),

                        AppSpacing.vertical24,

                        PrimaryButton(
                          text: l10n.studioNewProject,
                          icon: Icons.add_rounded,
                          onPressed: busy ? null : () => _createProject(state),
                        ),

                        AppSpacing.vertical24,

                        SectionHeader(title: l10n.studioProjects),

                        AppSpacing.vertical16,

                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: [
                            ChoiceChip(
                              label: Text(
                                '${l10n.studioActive} '
                                '(${state.activeProjects.length})',
                              ),
                              selected: !_showArchived,
                              onSelected: (_) {
                                setState(() {
                                  _showArchived = false;
                                });
                              },
                            ),

                            ChoiceChip(
                              label: Text(
                                '${l10n.studioArchived} '
                                '(${state.archivedProjects.length})',
                              ),
                              selected: _showArchived,
                              onSelected: (_) {
                                setState(() {
                                  _showArchived = true;
                                });
                              },
                            ),
                          ],
                        ),

                        AppSpacing.vertical16,

                        if (visible.isEmpty)
                          AppCard(
                            child: EmptyStateWidget(
                              title: l10n.studioNoProjects,
                              description: _showArchived
                                  ? l10n.studioNoArchived
                                  : l10n.studioEmptyDescription,
                              icon: Icons.work_outline,
                            ),
                          ),

                        for (final project in visible) ...[
                          StudioProjectCard(
                            key: ValueKey(project.id),
                            project: project,
                            onTap: busy
                                ? () {}
                                : () => _openProject(project.id),
                          ),

                          AppSpacing.vertical12,
                        ],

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
