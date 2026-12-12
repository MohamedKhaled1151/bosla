import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/data/models/category/category_model.dart';

import '../../logic/categories_cubit.dart';
import '../../logic/categories_state.dart';

import 'category_editor_screen.dart';

class CategoriesScreen extends StatelessWidget {
  const CategoriesScreen({super.key});

  Future<void> _openEditor(
    BuildContext context, [
    CategoryModel? category,
  ]) async {
    final cubit = context.read<CategoriesCubit>();

    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => BlocProvider.value(
          value: cubit,
          child: CategoryEditorScreen(category: category),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<CategoriesCubit>();

    return BlocBuilder<CategoriesCubit, CategoriesState>(
      builder: (context, state) {
        return Scaffold(
          appBar: AppBar(
            title: const Text('Categories'),
            actions: [
              IconButton(
                onPressed: cubit.loadCategories,
                icon: const Icon(Icons.refresh),
              ),
            ],
          ),
          floatingActionButton: FloatingActionButton.extended(
            onPressed: state.isSaving ? null : () => _openEditor(context),
            icon: const Icon(Icons.add),
            label: const Text('Category'),
          ),
          body: SafeArea(
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                children: [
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
                      onRefresh: cubit.loadCategories,
                      child: ListView(
                        physics: const AlwaysScrollableScrollPhysics(),
                        padding: const EdgeInsets.only(bottom: 90),
                        children: [
                          if (state.visibleCategories.isEmpty &&
                              !state.isLoading)
                            const Padding(
                              padding: EdgeInsets.all(32),
                              child: Center(child: Text('No categories found')),
                            ),

                          ...state.visibleCategories.map((category) {
                            final color = Color(
                              int.tryParse(
                                    'FF${category.color.substring(1)}',
                                    radix: 16,
                                  ) ??
                                  0xFF64748B,
                            );

                            return Card(
                              child: ListTile(
                                leading: Icon(
                                  Icons.folder_outlined,
                                  color: color,
                                ),
                                title: Text(category.name),
                                subtitle: Text(
                                  category.description ?? 'Activity category',
                                ),
                                onTap: () => _openEditor(context, category),
                                trailing: PopupMenuButton<String>(
                                  onSelected: (value) {
                                    if (value == 'edit') {
                                      _openEditor(context, category);
                                    } else {
                                      cubit.setArchived(
                                        category.id,
                                        !category.isArchived,
                                      );
                                    }
                                  },
                                  itemBuilder: (_) => [
                                    const PopupMenuItem(
                                      value: 'edit',
                                      child: Text('Edit'),
                                    ),
                                    PopupMenuItem(
                                      value: 'archive',
                                      child: Text(
                                        category.isArchived
                                            ? 'Restore'
                                            : 'Archive',
                                      ),
                                    ),
                                  ],
                                ),
                              ),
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
