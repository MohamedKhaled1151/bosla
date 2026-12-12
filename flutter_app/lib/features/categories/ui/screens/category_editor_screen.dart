import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/data/models/category/category_model.dart';

import '../../logic/categories_cubit.dart';
import '../../logic/categories_state.dart';

class CategoryEditorScreen extends StatefulWidget {
  const CategoryEditorScreen({super.key, this.category});

  final CategoryModel? category;

  @override
  State<CategoryEditorScreen> createState() => _CategoryEditorScreenState();
}

class _CategoryEditorScreenState extends State<CategoryEditorScreen> {
  final _formKey = GlobalKey<FormState>();

  late final TextEditingController _name;
  late final TextEditingController _description;

  late String _color;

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

    _name = TextEditingController(text: widget.category?.name ?? '');

    _description = TextEditingController(
      text: widget.category?.description ?? '',
    );

    _color = widget.category?.color ?? colors.first;
  }

  @override
  void dispose() {
    _name.dispose();
    _description.dispose();

    super.dispose();
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;

    final success = await context.read<CategoriesCubit>().saveCategory(
      id: widget.category?.id,
      request: CategoryRequest(
        name: _name.text,
        description: _description.text.trim().isEmpty
            ? null
            : _description.text.trim(),
        color: _color,
        icon: widget.category?.icon ?? 'folder',
      ),
    );

    if (!mounted) return;

    if (success) {
      Navigator.of(context).pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<CategoriesCubit, CategoriesState>(
      builder: (context, state) {
        return Scaffold(
          appBar: AppBar(
            title: Text(
              widget.category == null ? 'Create Category' : 'Edit Category',
            ),
          ),
          body: SafeArea(
            child: Form(
              key: _formKey,
              child: ListView(
                padding: const EdgeInsets.all(24),
                children: [
                  TextFormField(
                    controller: _name,
                    enabled: !state.isSaving,
                    maxLength: 100,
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
                  ),

                  const SizedBox(height: 20),

                  TextFormField(
                    controller: _description,
                    enabled: !state.isSaving,
                    maxLines: 3,
                    decoration: const InputDecoration(
                      labelText: 'Description (optional)',
                    ),
                  ),

                  const SizedBox(height: 28),

                  const Text('Category color'),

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
                        label: CircleAvatar(radius: 12, backgroundColor: color),
                        onSelected: state.isSaving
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
                      style: TextStyle(
                        color: Theme.of(context).colorScheme.error,
                      ),
                    ),
                  ],

                  const SizedBox(height: 32),

                  FilledButton(
                    onPressed: state.isSaving ? null : _save,
                    child: Text(state.isSaving ? 'Saving...' : 'Save Category'),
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
