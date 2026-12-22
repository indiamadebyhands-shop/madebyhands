import 'package:flutter/material.dart';
import 'package:madebyhands/core/widgets/list_search_field.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:madebyhands/core/theme/app_theme.dart';
import 'package:madebyhands/features/admin/presentation/bloc/admin_bloc.dart';

class CategoryManagementView extends StatefulWidget {
  const CategoryManagementView({super.key});

  @override
  State<CategoryManagementView> createState() => _CategoryManagementViewState();
}

class _CategoryManagementViewState extends State<CategoryManagementView> {
  String _query = '';

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<AdminBloc, AdminState>(
      buildWhen: (previous, current) =>
          previous.categories != current.categories ||
          previous.isLoading != current.isLoading,
      builder: (context, state) {
        final categories = state.categories
            .where((category) => matchesSearch(_query, [category]))
            .toList();
        return Scaffold(
          backgroundColor: Colors.transparent,
          floatingActionButton: FloatingActionButton.extended(
            heroTag: null,
            onPressed: () => _showAddCategoryDialog(context),
            icon: const Icon(Icons.add),
            label: const Text('New category'),
          ),
          body: Column(
            children: [
              ListSearchField(
                hint: 'Search categories',
                onChanged: (value) => setState(() => _query = value),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(15, 4, 15, 0),
                child: Align(
                  alignment: Alignment.centerRight,
                  child: TextButton.icon(
                    onPressed: () => _confirmResetToDefaults(context),
                    icon: const Icon(Icons.restart_alt, size: 18),
                    label: const Text('Reset to defaults'),
                  ),
                ),
              ),
              Expanded(
                child: RefreshIndicator(
                  onRefresh: () async =>
                      context.read<AdminBloc>().add(AdminLoadDataRequested()),
                  child: categories.isEmpty
                      ? ListView(
                          physics: const AlwaysScrollableScrollPhysics(),
                          children: [
                            const SizedBox(height: 160),
                            Center(
                              child: state.isLoading
                                  ? const CircularProgressIndicator()
                                  : Text(
                                      state.categories.isEmpty
                                          ? 'No categories yet. Add one!'
                                          : 'No categories match your search.',
                                    ),
                            ),
                          ],
                        )
                      : ListView.builder(
                          padding: const EdgeInsets.fromLTRB(15, 4, 15, 90),
                          physics: const AlwaysScrollableScrollPhysics(),
                          itemCount: categories.length,
                          itemBuilder: (context, index) {
                            final category = categories[index];
                            return Card(
                              child: ListTile(
                                leading: const CircleAvatar(
                                  backgroundColor: AppColors.outline,
                                  child: Icon(Icons.category, size: 20),
                                ),
                                title: Text(category),
                                subtitle: const Text('Shown to creators and buyers'),
                                trailing: IconButton(
                                  onPressed: () => _confirmDelete(context, category),
                                  icon: const Icon(Icons.delete_outline, color: Colors.redAccent),
                                  tooltip: 'Delete category',
                                ),
                              ),
                            );
                          },
                        ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Future<void> _confirmDelete(BuildContext context, String category) async {
    final adminBloc = context.read<AdminBloc>();
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Delete category?'),
        content: Text(
          '"$category" will no longer be offered to creators. Existing products keep their category.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            style: FilledButton.styleFrom(backgroundColor: Colors.redAccent),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (confirmed == true) adminBloc.add(AdminDeleteCategoryRequested(category));
  }

  Future<void> _confirmResetToDefaults(BuildContext context) async {
    final adminBloc = context.read<AdminBloc>();
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Reset categories to defaults?'),
        content: const Text(
          'This deletes every category currently listed here and replaces '
          'them with the app\'s built-in default set. Existing products '
          'keep whatever category they were tagged with; only what new '
          'creators are offered changes.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Reset'),
          ),
        ],
      ),
    );
    if (confirmed == true) adminBloc.add(AdminResetCategoriesRequested());
  }

  void _showAddCategoryDialog(BuildContext context) {
    final adminBloc = context.read<AdminBloc>();
    final controller = TextEditingController();
    final formKey = GlobalKey<FormState>();
    showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Add category'),
        content: Form(
          key: formKey,
          child: TextFormField(
            controller: controller,
            autofocus: true,
            maxLength: 60,
            decoration: const InputDecoration(
              hintText: 'Category name (e.g. Candles)',
              helperText: 'Visible to all creators and buyers.',
            ),
            validator: (value) => (value?.trim().length ?? 0) < 2
                ? 'Enter at least 2 characters.'
                : null,
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () {
              if (!formKey.currentState!.validate()) return;
              adminBloc.add(AdminAddCategoryRequested(controller.text.trim()));
              Navigator.pop(dialogContext);
            },
            child: const Text('Add'),
          ),
        ],
      ),
    );
  }
}
