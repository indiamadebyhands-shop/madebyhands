import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:madebyhands/core/widgets/list_search_field.dart';
import 'package:image_picker/image_picker.dart';
import 'package:madebyhands/core/constants/image_upload.dart';
import 'package:madebyhands/core/theme/app_theme.dart';
import 'package:madebyhands/features/admin/domain/entities/admin_log_entry.dart';
import 'package:madebyhands/features/admin/domain/repositories/admin_log_repository.dart';
import 'package:madebyhands/features/stories/data/starter_stories.dart';
import 'package:madebyhands/features/stories/domain/story.dart';
import 'package:madebyhands/features/stories/domain/story_repository.dart';
import 'package:madebyhands/init_dependencies.dart';

/// Admin screen for the "Interesting Facts & Stories" carousel. Published
/// entries appear on the buyer and creator home screens straight away.
class AdminStoriesView extends StatefulWidget {
  const AdminStoriesView({super.key});

  @override
  State<AdminStoriesView> createState() => _AdminStoriesViewState();
}

class _AdminStoriesViewState extends State<AdminStoriesView> {
  late final StoryRepository _repository = serviceLocator<StoryRepository>();
  late final Stream<List<Story>> _stories = _repository.watchAll();
  bool _seeding = false;
  String _query = '';

  void _log(String action, String summary, String targetId) {
    serviceLocator<AdminLogRepository>().log(
      category: AdminLogCategory.stories,
      action: action,
      summary: summary,
      targetId: targetId,
    );
  }

  void _toast(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _edit([Story? story, int nextOrder = 1]) async {
    final result = await showDialog<_EditorResult>(
      context: context,
      barrierDismissible: false,
      builder: (_) => _StoryEditorDialog(
        repository: _repository,
        story: story,
        nextOrder: nextOrder,
        onLog: _log,
      ),
    );
    switch (result) {
      case _EditorResult.saved:
        _toast(
          story == null || story.isDraft ? 'Story added.' : 'Story updated.',
        );
      case _EditorResult.draft:
        _toast('Saved as a draft. Tap it to carry on editing.');
      case _EditorResult.discarded || null:
        break;
    }
  }

  Future<void> _togglePublished(Story story, bool published) async {
    try {
      await _repository.setPublished(story.id, published);
      _log(
        published ? 'story.published' : 'story.unpublished',
        '${published ? 'Published' : 'Hid'} "${story.title}"',
        story.id,
      );
    } catch (_) {
      _toast('Could not update "${story.title}". Please try again.');
    }
  }

  Future<void> _delete(Story story) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete this entry?'),
        content: Text(
          '"${story.title}" will be removed for everyone. This can\'t be undone.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text(
              'Delete',
              style: TextStyle(color: Colors.redAccent),
            ),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    try {
      await _repository.delete(story.id);
      _log('story.deleted', 'Deleted "${story.title}"', story.id);
      _toast('Deleted.');
    } catch (_) {
      _toast('Could not delete "${story.title}". Please try again.');
    }
  }

  Future<void> _addStarters() async {
    setState(() => _seeding = true);
    try {
      for (final story in starterStories) {
        await _repository.save(story);
      }
      _log('story.seeded', 'Added the starter stories', '');
      _toast('Starter stories added.');
    } catch (_) {
      _toast('Could not add the starter stories. Please try again.');
    } finally {
      if (mounted) setState(() => _seeding = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<List<Story>>(
      stream: _stories,
      builder: (context, snapshot) {
        final stories = snapshot.data ?? const <Story>[];
        final nextOrder = stories.isEmpty ? 1 : stories.last.sortOrder + 1;
        return Scaffold(
          backgroundColor: Colors.transparent,
          floatingActionButton: FloatingActionButton.extended(
            heroTag: null,
            onPressed: () => _edit(null, nextOrder),
            icon: const Icon(Icons.add),
            label: const Text('New entry'),
          ),
          body: _body(snapshot, stories),
        );
      },
    );
  }

  Widget _body(AsyncSnapshot<List<Story>> snapshot, List<Story> stories) {
    if (snapshot.hasError) {
      return const Center(
        child: Padding(
          padding: EdgeInsets.all(24),
          child: Text(
            'Could not load stories. Check your connection and try again.',
            textAlign: TextAlign.center,
          ),
        ),
      );
    }
    if (!snapshot.hasData) {
      return const Center(child: CircularProgressIndicator());
    }
    if (stories.isEmpty) {
      return ListView(
        padding: const EdgeInsets.all(24),
        children: [
          const SizedBox(height: 60),
          const Icon(
            Icons.auto_stories_outlined,
            size: 56,
            color: AppColors.mutedText,
          ),
          const SizedBox(height: 12),
          const Text(
            'No stories or facts yet',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 6),
          const Text(
            'Entries you publish appear on every buyer and creator home screen.',
            textAlign: TextAlign.center,
            style: TextStyle(color: AppColors.mutedText),
          ),
          const SizedBox(height: 20),
          Center(
            child: OutlinedButton.icon(
              onPressed: _seeding ? null : _addStarters,
              icon: _seeding
                  ? const SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.library_add_outlined),
              label: const Text('Add the 3 starter stories'),
            ),
          ),
        ],
      );
    }
    final shown = stories
        .where(
          (story) => matchesSearch(_query, [story.title, story.description]),
        )
        .toList();
    return Column(
      children: [
        ListSearchField(
          hint: 'Search stories and facts',
          onChanged: (value) => setState(() => _query = value),
        ),
        Expanded(
          child: shown.isEmpty
              ? const Center(
                  child: Text(
                    'No stories or facts match your search.',
                    style: TextStyle(color: AppColors.mutedText),
                  ),
                )
              : ListView.builder(
                  padding: const EdgeInsets.fromLTRB(15, 15, 15, 90),
                  itemCount: shown.length,
                  itemBuilder: (context, index) {
                    final story = shown[index];
                    return Card(
                      child: ListTile(
                        onTap: () => _edit(story),
                        leading: ClipRRect(
                          borderRadius: BorderRadius.circular(8),
                          child: SizedBox(
                            width: 52,
                            height: 52,
                            child: story.imageUrl.startsWith('http')
                                ? Image.network(
                                    story.imageUrl,
                                    cacheWidth: 156,
                                    fit: BoxFit.cover,
                                    errorBuilder: (_, _, _) => const ColoredBox(
                                      color: AppColors.outline,
                                      child: Icon(
                                        Icons.image_not_supported_outlined,
                                      ),
                                    ),
                                  )
                                : const ColoredBox(
                                    color: AppColors.outline,
                                    child: Icon(Icons.image_outlined),
                                  ),
                          ),
                        ),
                        title: Text(
                          story.title.isEmpty ? 'Untitled draft' : story.title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        subtitle: Text(
                          story.isDraft
                              ? '${story.kind.label} · Draft — tap to finish'
                              : '${story.kind.label} · ${story.isPublished ? 'Visible' : 'Hidden'}',
                        ),
                        trailing: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            // A draft is published by finishing it in the editor.
                            if (!story.isDraft)
                              Switch(
                                value: story.isPublished,
                                onChanged: (value) =>
                                    _togglePublished(story, value),
                              ),
                            IconButton(
                              onPressed: () => _delete(story),
                              icon: const Icon(
                                Icons.delete_outline,
                                color: Colors.redAccent,
                              ),
                              tooltip: 'Delete entry',
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
        ),
      ],
    );
  }
}

enum _EditorResult { saved, draft, discarded }

class _StoryEditorDialog extends StatefulWidget {
  final StoryRepository repository;
  final Story? story;
  final int nextOrder;
  final void Function(String action, String summary, String targetId) onLog;

  const _StoryEditorDialog({
    required this.repository,
    required this.story,
    required this.nextOrder,
    required this.onLog,
  });

  @override
  State<_StoryEditorDialog> createState() => _StoryEditorDialogState();
}

class _StoryEditorDialogState extends State<_StoryEditorDialog> {
  static const _maxTitle = 80;
  static const _maxDescription = 3000;

  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _title = TextEditingController(
    text: widget.story?.title ?? '',
  );
  late final TextEditingController _description = TextEditingController(
    text: widget.story?.description ?? '',
  );
  late StoryKind _kind = widget.story?.kind ?? StoryKind.story;
  late bool _published = _initialPublished;
  Uint8List? _imageBytes;
  bool _saving = false;
  String? _error;

  /// New entries and drafts are visible once finished, unless switched off.
  bool get _initialPublished {
    final story = widget.story;
    return story == null || story.isDraft || story.isPublished;
  }

  bool get _hasChanges {
    final story = widget.story;
    return _imageBytes != null ||
        _title.text.trim() != (story?.title ?? '') ||
        _description.text.trim() != (story?.description ?? '') ||
        _kind != (story?.kind ?? StoryKind.story) ||
        _published != _initialPublished;
  }

  /// Back, Cancel or the system back gesture. Nothing is lost: new entries
  /// and drafts are kept as a draft; edits to a finished entry are offered
  /// for saving.
  Future<void> _leave() async {
    if (_saving) return;
    if (!_hasChanges) {
      Navigator.pop(context, _EditorResult.discarded);
      return;
    }
    final story = widget.story;
    if (story == null || story.isDraft) {
      if (await _saveDraft()) return;
    }
    if (!mounted) return;
    final choice = await showDialog<_EditorResult>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Save your changes?'),
        content: Text(
          story == null || story.isDraft
              ? 'The draft could not be saved. Check your connection.'
              : 'You changed this entry but haven\'t saved it.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, _EditorResult.discarded),
            child: const Text('Discard'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Keep editing'),
          ),
          if (story != null && !story.isDraft)
            FilledButton(
              onPressed: () => Navigator.pop(context, _EditorResult.saved),
              child: const Text('Save'),
            ),
        ],
      ),
    );
    if (!mounted) return;
    if (choice == _EditorResult.discarded) {
      Navigator.pop(context, _EditorResult.discarded);
    } else if (choice == _EditorResult.saved) {
      await _save();
    }
  }

  /// Keeps the unfinished entry as a hidden draft. Returns false on failure.
  Future<bool> _saveDraft() async {
    final existing = widget.story;
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      await widget.repository.save(
        Story(
          id: existing?.id ?? '',
          title: _title.text.trim(),
          description: _description.text.trim(),
          imageUrl: existing?.imageUrl ?? '',
          kind: _kind,
          isPublished: false,
          isDraft: true,
          sortOrder: existing?.sortOrder ?? widget.nextOrder,
        ),
        imageBytes: _imageBytes,
      );
      if (mounted) Navigator.pop(context, _EditorResult.draft);
      return true;
    } catch (_) {
      if (mounted) setState(() => _saving = false);
      return false;
    }
  }

  @override
  void dispose() {
    _title.dispose();
    _description.dispose();
    super.dispose();
  }

  Future<void> _pickImage() async {
    try {
      final picked = await ImagePicker().pickImage(
        source: ImageSource.gallery,
        imageQuality: kImageQuality,
        maxWidth: kProductImageMaxSide,
        maxHeight: kProductImageMaxSide,
      );
      if (picked == null) return;
      final bytes = await picked.readAsBytes();
      if (mounted) setState(() => _imageBytes = bytes);
    } catch (_) {
      if (mounted) setState(() => _error = 'Could not open that photo.');
    }
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    final existing = widget.story;
    if (_imageBytes == null && (existing?.imageUrl ?? '').isEmpty) {
      setState(() => _error = 'Please add a cover picture.');
      return;
    }
    setState(() {
      _saving = true;
      _error = null;
    });
    final entry = Story(
      id: existing?.id ?? '',
      title: _title.text.trim(),
      description: _description.text.trim(),
      imageUrl: existing?.imageUrl ?? '',
      kind: _kind,
      isPublished: _published,
      sortOrder: existing?.sortOrder ?? widget.nextOrder,
    );
    final isNew = existing == null || existing.isDraft;
    try {
      final id = await widget.repository.save(entry, imageBytes: _imageBytes);
      widget.onLog(
        isNew ? 'story.created' : 'story.updated',
        '${isNew ? 'Added' : 'Edited'} ${_kind.label.toLowerCase()} "${entry.title}"',
        id,
      );
      if (mounted) Navigator.pop(context, _EditorResult.saved);
    } catch (_) {
      if (mounted) {
        setState(() {
          _saving = false;
          _error = 'Could not save. Check your connection and try again.';
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final existingImage = widget.story?.imageUrl ?? '';
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _leave();
      },
      child: AlertDialog(
        title: Text(
          widget.story == null
              ? 'New entry'
              : widget.story!.isDraft
              ? 'Finish draft'
              : 'Edit entry',
        ),
        content: SizedBox(
          width: 460,
          child: Form(
            key: _formKey,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SegmentedButton<StoryKind>(
                    segments: [
                      for (final kind in StoryKind.values)
                        ButtonSegment(value: kind, label: Text(kind.label)),
                    ],
                    selected: {_kind},
                    onSelectionChanged: _saving
                        ? null
                        : (value) => setState(() => _kind = value.first),
                  ),
                  const SizedBox(height: 14),
                  TextFormField(
                    controller: _title,
                    enabled: !_saving,
                    maxLength: _maxTitle,
                    textCapitalization: TextCapitalization.sentences,
                    decoration: const InputDecoration(labelText: 'Title'),
                    validator: (value) => (value ?? '').trim().isEmpty
                        ? 'Please enter a title'
                        : null,
                  ),
                  const SizedBox(height: 6),
                  TextFormField(
                    controller: _description,
                    enabled: !_saving,
                    minLines: 4,
                    maxLines: 8,
                    maxLength: _maxDescription,
                    textCapitalization: TextCapitalization.sentences,
                    decoration: const InputDecoration(
                      labelText: 'Text',
                      alignLabelWithHint: true,
                    ),
                    validator: (value) => (value ?? '').trim().isEmpty
                        ? 'Please write something'
                        : null,
                  ),
                  const SizedBox(height: 8),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(12),
                    child: AspectRatio(
                      aspectRatio: 16 / 9,
                      child: _imageBytes != null
                          ? Image.memory(_imageBytes!, fit: BoxFit.cover)
                          : existingImage.startsWith('http')
                          ? Image.network(
                              existingImage,
                              fit: BoxFit.cover,
                              errorBuilder: (_, _, _) => const ColoredBox(
                                color: AppColors.outline,
                                child: Icon(Icons.image_not_supported_outlined),
                              ),
                            )
                          : const ColoredBox(
                              color: AppColors.outline,
                              child: Icon(Icons.image_outlined, size: 40),
                            ),
                    ),
                  ),
                  Align(
                    alignment: Alignment.centerLeft,
                    child: TextButton.icon(
                      onPressed: _saving ? null : _pickImage,
                      icon: const Icon(Icons.photo_library_outlined),
                      label: Text(
                        _imageBytes != null || existingImage.isNotEmpty
                            ? 'Change picture'
                            : 'Add picture',
                      ),
                    ),
                  ),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('Visible to everyone'),
                    value: _published,
                    onChanged: _saving
                        ? null
                        : (value) => setState(() => _published = value),
                  ),
                  if (_error != null)
                    Padding(
                      padding: const EdgeInsets.only(top: 6),
                      child: Text(
                        _error!,
                        style: const TextStyle(color: Colors.redAccent),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: _saving ? null : _leave,
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: _saving ? null : _save,
            child: _saving
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: Colors.white,
                    ),
                  )
                : const Text('Save'),
          ),
        ],
      ),
    );
  }
}
