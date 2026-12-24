import 'package:flutter/material.dart';

import '../../../../core/di/injection.dart';

import '../../../../core/data/models/task/task_model.dart';
import '../../../../core/data/repositories/task/task_repository.dart';

import '../../../../core/themes/app_spacing.dart';

import '../../../../core/utils/extensions/context_extensions.dart';

class FocusTaskPicker extends StatefulWidget {
  const FocusTaskPicker({super.key});

  static Future<TaskModel?> show(BuildContext context) {
    return showModalBottomSheet<TaskModel>(
      context: context,

      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: true,

      builder: (_) => const FocusTaskPicker(),
    );
  }

  @override
  State<FocusTaskPicker> createState() =>
      _FocusTaskPickerState();
}

class _FocusTaskPickerState extends State<FocusTaskPicker> {
  late Future<List<TaskModel>> _future;

  String _query = '';

  @override
  void initState() {
    super.initState();

    _future = getIt<TaskRepository>().getTasks();
  }

  @override
  Widget build(BuildContext context) {
    final ar =
        Localizations.localeOf(context).languageCode == 'ar';

    return Padding(
      padding: EdgeInsets.only(
        bottom: MediaQuery.viewInsetsOf(context).bottom,
      ),

      child: SizedBox(
        height: MediaQuery.sizeOf(context).height * 0.65,

        child: Column(
          children: [
            Text(
              ar ? 'اختار مهمة' : 'Choose a task',

              style: context.textTheme.titleLarge,
            ),

            Padding(
              padding: AppSpacing.cardPadding,

              child: TextField(
                decoration: InputDecoration(
                  hintText: ar ? 'ابحث عن مهمة' : 'Search tasks',

                  prefixIcon: const Icon(Icons.search_rounded),
                ),

                onChanged: (value) {
                  setState(() {
                    _query = value.trim().toLowerCase();
                  });
                },
              ),
            ),

            Expanded(
              child: FutureBuilder<List<TaskModel>>(
                future: _future,

                builder: (context, snapshot) {
                  if (snapshot.hasError) {
                    return Center(
                      child: TextButton.icon(
                        onPressed: () {
                          setState(() {
                            _future =
                                getIt<TaskRepository>().getTasks();
                          });
                        },

                        icon: const Icon(Icons.refresh),

                        label: Text(
                          ar ? 'إعادة المحاولة' : 'Try again',
                        ),
                      ),
                    );
                  }

                  if (!snapshot.hasData) {
                    return const Center(
                      child: CircularProgressIndicator(),
                    );
                  }

                  final tasks = snapshot.data!
                      .where(
                        (task) =>
                    !task.isCompleted &&
                        !task.isCancelled &&
                        task.title
                            .toLowerCase()
                            .contains(_query),
                  )
                      .toList();

                  if (tasks.isEmpty) {
                    return Center(
                      child: Text(
                        ar
                            ? 'لا توجد مهام متاحة'
                            : 'No available tasks',
                      ),
                    );
                  }

                  return ListView.builder(
                    itemCount: tasks.length,

                    itemBuilder: (context, index) {
                      final task = tasks[index];

                      return ListTile(
                        leading: Icon(
                          task.projectId == null
                              ? Icons.task_alt_rounded
                              : Icons.work_outline_rounded,

                          color: context.colorScheme.primary,
                        ),

                        title: Text(
                          task.title,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),

                        subtitle:
                        task.estimatedDurationSeconds == null
                            ? null
                            : Text(
                          '${(task.estimatedDurationSeconds! / 60).ceil()} '
                              '${ar ? "دقيقة" : "min"}',
                        ),

                        trailing: const Icon(
                          Icons.chevron_right_rounded,
                        ),

                        onTap: () {
                          Navigator.of(context).pop(task);
                        },
                      );
                    },
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}