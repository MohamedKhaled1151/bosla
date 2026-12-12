import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/data/models/activity/activity_model.dart';
import '../../../../core/data/models/category/category_model.dart';

import '../../logic/activities_cubit.dart';
import '../../logic/activities_state.dart';

class ActivityEditorScreen extends StatefulWidget {
  const ActivityEditorScreen({super.key, this.activity});

  final ActivityModel? activity;

  @override
  State<ActivityEditorScreen> createState() => _ActivityEditorScreenState();
}

class _ActivityEditorScreenState extends State<ActivityEditorScreen> {
  final _formKey = GlobalKey<FormState>();

  late final TextEditingController _name;
  late final TextEditingController _description;

  late String _color;

  String? _categoryId;

  static const colors = [
    '#60A5FA',
    '#34D399',
    '#F59E0B',
    '#A78BFA',
    '#F87171',
    '#64748B',
  ];

  @override
  void initState() {
    super.initState();

    _name = TextEditingController(text: widget.activity?.name ?? '');

    _description = TextEditingController(
      text: widget.activity?.description ?? '',
    );

    _color = widget.activity?.color ?? colors.first;

    _categoryId = widget.activity?.categoryId;
  }

  @override
  void dispose() {
    _name.dispose();
    _description.dispose();

    super.dispose();
  }

  // Create New Category

  Future<void> _createCategory() async {
    final cubit = context.read<ActivitiesCubit>();

    final request = await showDialog<CategoryRequest>(
      context: context,
      builder: (_) => const _CreateCategoryDialog(),
    );

    if (!mounted || request == null) return;

    final category = await cubit.createCategory(request);

    if (!mounted || category == null) return;

    setState(() {
      _categoryId = category.id;
    });

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('${category.name} created successfully.')),
    );
  }

  // Save Activity

  Future<void> _save() async {
    if (!(_formKey.currentState?.validate() ?? false)) {
      return;
    }

    FocusScope.of(context).unfocus();

    final success = await context.read<ActivitiesCubit>().saveActivity(
      id: widget.activity?.id,

      request: ActivityRequest(
        name: _name.text,

        description: _description.text.trim().isEmpty
            ? null
            : _description.text.trim(),

        color: _color,

        categoryId: _categoryId,

        icon: widget.activity?.icon ?? 'bolt',
      ),
    );

    if (!mounted) return;

    if (success) {
      Navigator.of(context).pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return BlocBuilder<ActivitiesCubit, ActivitiesState>(
      builder: (context, state) {
        final isBusy = state.isSaving || state.isLoading;

        final categories = state.categories
            .where((item) => !item.isArchived || item.id == _categoryId)
            .toList();

        final selectedCategory =
            categories.any((item) => item.id == _categoryId)
            ? _categoryId!
            : '';

        return PopScope(
          canPop: !state.isSaving,

          child: Scaffold(
            appBar: AppBar(
              title: Text(
                widget.activity == null ? 'Create Activity' : 'Edit Activity',
              ),
            ),

            body: SafeArea(
              child: Form(
                key: _formKey,

                child: ListView(
                  padding: const EdgeInsets.all(24),

                  children: [
                    // Activity Name
                    TextFormField(
                      controller: _name,
                      enabled: !isBusy,
                      maxLength: 150,

                      decoration: const InputDecoration(
                        labelText: 'Activity name',
                        hintText: 'Study Flutter',
                      ),

                      validator: (value) {
                        if (value == null || value.trim().isEmpty) {
                          return 'Enter an activity name';
                        }

                        return null;
                      },
                    ),

                    const SizedBox(height: 20),

                    // Activity Description
                    TextFormField(
                      controller: _description,
                      enabled: !isBusy,
                      maxLines: 3,

                      decoration: const InputDecoration(
                        labelText: 'Description (optional)',
                      ),
                    ),

                    const SizedBox(height: 24),

                    // Category Header
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            'Category',
                            style: theme.textTheme.titleMedium,
                          ),
                        ),

                        IconButton(
                          tooltip: 'Refresh categories',

                          onPressed: isBusy
                              ? null
                              : context.read<ActivitiesCubit>().loadCategories,

                          icon: const Icon(Icons.refresh_outlined),
                        ),

                        TextButton.icon(
                          onPressed: isBusy ? null : _createCategory,

                          icon: const Icon(Icons.add),

                          label: const Text('New'),
                        ),
                      ],
                    ),

                    const SizedBox(height: 10),

                    // Category Selector
                    DropdownButtonFormField<String>(
                      key: ValueKey(selectedCategory),

                      initialValue: selectedCategory,

                      isExpanded: true,

                      decoration: const InputDecoration(
                        prefixIcon: Icon(Icons.folder_outlined),
                        hintText: 'Select a category',
                      ),

                      items: [
                        const DropdownMenuItem<String>(
                          value: '',
                          child: Text('No category'),
                        ),

                        ...categories.map(
                          (item) => DropdownMenuItem<String>(
                            value: item.id,

                            child: Text(
                              item.isArchived
                                  ? '${item.name} (Archived)'
                                  : item.name,

                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ),
                      ],

                      onChanged: isBusy
                          ? null
                          : (value) {
                              setState(() {
                                _categoryId = value == null || value.isEmpty
                                    ? null
                                    : value;
                              });
                            },
                    ),

                    if (categories.isEmpty) ...[
                      const SizedBox(height: 12),

                      Text(
                        'No categories available. Create your first category.',
                        style: theme.textTheme.bodySmall,
                      ),

                      const SizedBox(height: 8),

                      OutlinedButton.icon(
                        onPressed: isBusy ? null : _createCategory,

                        icon: const Icon(Icons.create_new_folder_outlined),

                        label: const Text('Create Category'),
                      ),
                    ],

                    const SizedBox(height: 28),

                    // Activity Color
                    Text('Activity color', style: theme.textTheme.titleMedium),

                    const SizedBox(height: 12),

                    Wrap(
                      spacing: 12,
                      runSpacing: 12,

                      children: colors.map((hex) {
                        final color = Color(
                          int.parse('FF${hex.substring(1)}', radix: 16),
                        );

                        return ChoiceChip(
                          selected: _color == hex,

                          label: CircleAvatar(
                            radius: 12,
                            backgroundColor: color,
                          ),

                          onSelected: isBusy
                              ? null
                              : (_) {
                                  setState(() {
                                    _color = hex;
                                  });
                                },
                        );
                      }).toList(),
                    ),

                    if (state.errorMessage != null) ...[
                      const SizedBox(height: 16),

                      Text(
                        state.errorMessage!,

                        style: TextStyle(color: theme.colorScheme.error),
                      ),
                    ],

                    const SizedBox(height: 32),

                    // Save Button
                    if (isBusy)
                      const Padding(
                        padding: EdgeInsets.only(bottom: 16),
                        child: LinearProgressIndicator(),
                      ),

                    FilledButton(
                      onPressed:
                          isBusy ||
                              (_categoryId != null && selectedCategory.isEmpty)
                          ? null
                          : _save,

                      child: Text(
                        state.isSaving ? 'Saving...' : 'Save Activity',
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

// Create Category Dialog

class _CreateCategoryDialog extends StatefulWidget {
  const _CreateCategoryDialog();

  @override
  State<_CreateCategoryDialog> createState() => _CreateCategoryDialogState();
}

class _CreateCategoryDialogState extends State<_CreateCategoryDialog> {
  final _formKey = GlobalKey<FormState>();

  final _controller = TextEditingController();

  String _color = '#60A5FA';

  static const colors = [
    '#60A5FA',
    '#34D399',
    '#F59E0B',
    '#A78BFA',
    '#F87171',
    '#64748B',
  ];

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _submit() {
    if (!(_formKey.currentState?.validate() ?? false)) {
      return;
    }

    Navigator.of(context).pop(
      CategoryRequest(
        name: _controller.text.trim(),
        color: _color,
        icon: 'folder',
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Create Category'),

      content: SingleChildScrollView(
        child: Form(
          key: _formKey,

          child: Column(
            mainAxisSize: MainAxisSize.min,

            crossAxisAlignment: CrossAxisAlignment.start,

            children: [
              TextFormField(
                controller: _controller,
                autofocus: true,
                maxLength: 100,

                textCapitalization: TextCapitalization.words,

                decoration: const InputDecoration(
                  labelText: 'Category name',
                  hintText: 'Learning',
                ),

                validator: (value) {
                  if (value == null || value.trim().isEmpty) {
                    return 'Enter a category name';
                  }

                  return null;
                },

                onFieldSubmitted: (_) => _submit(),
              ),

              const SizedBox(height: 16),

              const Text('Category color'),

              const SizedBox(height: 12),

              Wrap(
                spacing: 8,
                runSpacing: 8,

                children: colors.map((hex) {
                  final color = Color(
                    int.parse('FF${hex.substring(1)}', radix: 16),
                  );

                  return ChoiceChip(
                    selected: _color == hex,

                    label: CircleAvatar(radius: 10, backgroundColor: color),

                    onSelected: (_) {
                      setState(() {
                        _color = hex;
                      });
                    },
                  );
                }).toList(),
              ),
            ],
          ),
        ),
      ),

      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),

        FilledButton(onPressed: _submit, child: const Text('Create')),
      ],
    );
  }
}
