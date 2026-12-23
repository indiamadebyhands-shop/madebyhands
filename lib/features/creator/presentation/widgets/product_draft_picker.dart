import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:madebyhands/core/theme/app_theme.dart';
import 'package:madebyhands/features/buyer/presentation/theme/buyer_theme.dart';
import 'package:madebyhands/features/creator/presentation/models/product_draft.dart';

sealed class ProductDraftChoice {
  const ProductDraftChoice();
}

class NewProductChoice extends ProductDraftChoice {
  const NewProductChoice();
}

class EditDraftChoice extends ProductDraftChoice {
  final SavedProductDraft saved;
  const EditDraftChoice(this.saved);
}

/// Asks whether to finish one of the [drafts] or add a new product. Null when
/// the creator went back instead.
Future<ProductDraftChoice?> showProductDraftPicker(
  BuildContext context, {
  required String uid,
  required List<SavedProductDraft> drafts,
}) => showDialog<ProductDraftChoice>(
  context: context,
  barrierDismissible: false,
  builder: (_) => Theme(
    data: BuyerTheme.data,
    child: _ProductDraftPicker(uid: uid, drafts: drafts),
  ),
);

class _ProductDraftPicker extends StatefulWidget {
  final String uid;
  final List<SavedProductDraft> drafts;

  const _ProductDraftPicker({required this.uid, required this.drafts});

  @override
  State<_ProductDraftPicker> createState() => _ProductDraftPickerState();
}

class _ProductDraftPickerState extends State<_ProductDraftPicker> {
  late final _drafts = List.of(widget.drafts);

  static String _title(SavedProductDraft saved) =>
      saved.draft.name.trim().isEmpty
      ? 'Untitled product'
      : saved.draft.name.trim();

  Future<void> _delete(SavedProductDraft saved) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => Theme(
        data: BuyerTheme.data,
        child: AlertDialog(
          title: const Text('Delete this draft?'),
          content: Text('"${_title(saved)}" will be deleted from this device.'),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(dialogContext, true),
              child: const Text('Delete'),
            ),
          ],
        ),
      ),
    );
    if (confirmed != true) return;
    await ProductDraftStore.remove(widget.uid, saved.id);
    if (!mounted) return;
    setState(() => _drafts.remove(saved));
    if (_drafts.isEmpty) Navigator.pop(context, const NewProductChoice());
  }

  Widget _photo(SavedProductDraft saved) {
    final path = kIsWeb ? null : saved.draft.imagePaths.firstOrNull;
    return ClipRRect(
      borderRadius: BorderRadius.circular(10),
      child: Container(
        width: 44,
        height: 44,
        color: AppColors.primary.withValues(alpha: 0.1),
        child: path != null && File(path).existsSync()
            ? Image.file(File(path), fit: BoxFit.cover, cacheWidth: 132)
            : const Icon(Icons.edit_note, color: AppColors.primary),
      ),
    );
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: const Text('Finish a draft or start new?'),
    content: SizedBox(
      width: 400,
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (final saved in _drafts)
              Card(
                margin: const EdgeInsets.only(bottom: 8),
                child: ListTile(
                  contentPadding: const EdgeInsets.only(left: 12, right: 4),
                  leading: _photo(saved),
                  title: Text(
                    _title(saved),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontWeight: FontWeight.w600),
                  ),
                  subtitle: Text(
                    'Edit draft\n'
                    '${DateFormat('d MMM, h:mm a').format(saved.savedAt)}',
                    style: const TextStyle(fontSize: 12),
                  ),
                  trailing: IconButton(
                    tooltip: 'Delete draft',
                    icon: const Icon(Icons.delete_outline, size: 20),
                    onPressed: () => _delete(saved),
                  ),
                  onTap: () => Navigator.pop(context, EditDraftChoice(saved)),
                ),
              ),
          ],
        ),
      ),
    ),
    actions: [
      TextButton(
        onPressed: () => Navigator.pop(context),
        child: const Text('Cancel'),
      ),
      FilledButton.icon(
        onPressed: () => Navigator.pop(context, const NewProductChoice()),
        icon: const Icon(Icons.add, size: 18),
        label: const Text('Add new product'),
      ),
    ],
  );
}
