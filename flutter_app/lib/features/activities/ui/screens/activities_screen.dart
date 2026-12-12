import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/data/models/activity/activity_model.dart';

import '../../logic/activities_cubit.dart';
import '../../logic/activities_state.dart';

import '../widgets/activity_card.dart';
import 'activity_editor_screen.dart';

class ActivitiesScreen extends StatelessWidget {
  const ActivitiesScreen({super.key});

  Future<void> _openEditor(
    BuildContext context, [
    ActivityModel? activity,
  ]) async {
    final cubit = context.read<ActivitiesCubit>();

    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => BlocProvider.value(
          value: cubit,
          child: ActivityEditorScreen(activity: activity),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<ActivitiesCubit>();

    return BlocBuilder<ActivitiesCubit, ActivitiesState>(
      builder: (context, state) {
        return Scaffold(
          appBar: AppBar(
            title: const Text('Activities'),
            actions: [
              IconButton(
                onPressed: cubit.loadActivities,
                icon: const Icon(Icons.refresh),
              ),
            ],
          ),
          floatingActionButton: FloatingActionButton.extended(
            onPressed: state.isSaving ? null : () => _openEditor(context),
            icon: const Icon(Icons.add),
            label: const Text('Activity'),
          ),
          body: SafeArea(
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                children: [
                  TextField(
                    onChanged: cubit.search,
                    decoration: const InputDecoration(
                      hintText: 'Search activities',
                      prefixIcon: Icon(Icons.search),
                    ),
                  ),

                  const SizedBox(height: 16),

                  SegmentedButton<bool>(
                    segments: const [
                      ButtonSegment(value: false, label: Text('Active')),
                      ButtonSegment(value: true, label: Text('Archived')),
                    ],
                    selected: {state.showArchived},
                    onSelectionChanged: (values) {
                      cubit.toggleArchived(values.first);
                    },
                  ),

                  const SizedBox(height: 20),

                  if (state.isLoading || state.isSaving)
                    const LinearProgressIndicator(),

                  if (state.errorMessage != null)
                    Padding(
                      padding: const EdgeInsets.all(12),
                      child: Text(state.errorMessage!),
                    ),

                  Expanded(
                    child: RefreshIndicator(
                      onRefresh: cubit.loadActivities,
                      child: ListView(
                        physics: const AlwaysScrollableScrollPhysics(),
                        padding: const EdgeInsets.only(bottom: 90),
                        children: [
                          if (state.filteredActivities.isEmpty &&
                              !state.isLoading)
                            const Padding(
                              padding: EdgeInsets.all(32),
                              child: Column(
                                children: [
                                  Icon(Icons.bolt_outlined, size: 56),
                                  SizedBox(height: 16),
                                  Text('No activities found'),
                                  SizedBox(height: 8),
                                  Text(
                                    'Create an activity to start '
                                    'tracking your time.',
                                    textAlign: TextAlign.center,
                                  ),
                                ],
                              ),
                            ),

                          ...state.filteredActivities.map((activity) {
                            String? categoryName;

                            for (final category in state.categories) {
                              if (category.id == activity.categoryId) {
                                categoryName = category.name;
                                break;
                              }
                            }

                            return ActivityCard(
                              activity: activity,
                              categoryName: categoryName,
                              onEdit: () => _openEditor(context, activity),
                              onArchive: () {
                                cubit.setArchived(
                                  activity.id,
                                  !activity.isArchived,
                                );
                              },
                            );
                          }),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}
