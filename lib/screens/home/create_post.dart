import 'dart:async';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:sunite/models/post.dart';
import 'package:sunite/providers/auth_provider.dart';
import 'package:sunite/providers/post_provider.dart';
import 'package:sunite/utils/app_spacing.dart';

// 8. Create Post: one form for both post types, saved to Firestore through
// PostProvider. My Posts opens it with a post to edit.
class CreatePostScreen extends StatefulWidget {
  const CreatePostScreen({super.key, this.initialCategory, this.post});

  // Pre-set when opened from a Board
  final String? initialCategory;

  // The post to edit, or null for a new one
  final Post? post;

  @override
  State<CreatePostScreen> createState() => _CreatePostScreenState();
}

class _CreatePostScreenState extends State<CreatePostScreen> {
  static const _categories = Post.categories;
  static const _terms = ['Fall 2026', 'Spring 2027', 'Fall 2027'];

  final _formKey = GlobalKey<FormState>();
  final _titleController = TextEditingController();
  final _descriptionController = TextEditingController();
  final _fieldController = TextEditingController();
  final _dateController = TextEditingController();

  PostType _kind = PostType.group;
  late String _category = _categories.contains(widget.initialCategory)
      ? widget.initialCategory!
      : _categories.first;
  String _term = 'Spring 2027';
  int _capacity = 5;
  final List<String> _lookingFor = [];

  // Members already in the group; the capacity can't go below this
  int _members = 0;
  StreamSubscription<int?>? _membersSubscription;

  bool get _isEditing => widget.post != null;
  int get _minCapacity => max(2, _members);

  @override
  void initState() {
    super.initState();
    final post = widget.post;
    if (post != null) _fillFrom(post);
  }

  void _fillFrom(Post post) {
    _titleController.text = post.title;
    _descriptionController.text = post.description;
    _fieldController.text = post.categoryField;
    _kind = post.type;
    if (_categories.contains(post.category)) _category = post.category;
    if (post.category == 'Events') _dateController.text = post.categoryExtra;
    if (post.category == 'Erasmus' && post.categoryExtra.isNotEmpty) {
      _term = post.categoryExtra;
    }
    if (post.capacity > 0) _capacity = post.capacity;
    _lookingFor.addAll(post.lookingFor);

    if (post.isGroup) {
      _membersSubscription =
          context.read<PostProvider>().memberCount(post.id).listen(
                (count) => setState(() => _members = count ?? 0),
                onError: (Object e) => debugPrint('Could not count members: $e'),
              );
    }
  }

  @override
  void dispose() {
    _membersSubscription?.cancel();
    _titleController.dispose();
    _descriptionController.dispose();
    _fieldController.dispose();
    _dateController.dispose();
    super.dispose();
  }




  Widget _label(String text) {
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.xs),
      child: Text(text, style: const TextStyle(fontWeight: FontWeight.w600)),
    );
  }


  InputDecoration _input(String hint) {
    return InputDecoration(
      hintText: hint,
      isDense: true,
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
    );
  }


  Widget _categoryField() {
    switch (_category) {
      case 'Course Groups':
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _label('Course code'),
            TextFormField(
              controller: _fieldController,
              decoration: _input('e.g. CS310'),
              textCapitalization: TextCapitalization.characters,
              validator: _required('Course code is required'),
            ),
          ],
        );
      case 'Erasmus':
        return Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _label('School'),
                  TextFormField(
                    controller: _fieldController,
                    decoration: _input('e.g. TU Delft'),
                    validator: _required('School is required'),
                  ),
                ],
              ),
            ),
            const SizedBox(width: AppSpacing.sm),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _label('Term'),
                  DropdownButtonFormField<String>(
                    value: _term,
                    decoration: _input(''),
                    items: [
                      for (final term in {..._terms, _term})
                        DropdownMenuItem(value: term, child: Text(term)),
                    ],
                    onChanged: (value) =>
                        setState(() => _term = value ?? _term),
                  ),
                ],
              ),
            ),
          ],
        );
      case 'Events':
        return Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _label('Event name'),
                  TextFormField(
                    controller: _fieldController,
                    decoration: _input('e.g. Career Fair'),
                    validator: _required('Event name is required'),
                  ),
                ],
              ),
            ),
            const SizedBox(width: AppSpacing.sm),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _label('Date'),
                  TextFormField(
                    controller: _dateController,
                    decoration: _input('e.g. 14 Dec'),
                  ),
                ],
              ),
            ),
          ],
        );
      default:

        return const SizedBox.shrink();
    }
  }


  FormFieldValidator<String> _required(String message) {
    return (value) =>
        value == null || value.trim().isEmpty ? message : null;
  }

  Future<void> _addTag() async {
    final controller = TextEditingController();
    final tag = await showDialog<String>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Add a tag'),
        content: TextField(
          controller: controller,
          autofocus: true,
          decoration: const InputDecoration(hintText: 'e.g. Flutter'),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () =>
                Navigator.pop(dialogContext, controller.text.trim()),
            child: const Text('Add'),
          ),
        ],
      ),
    );
    if (tag != null && tag.isNotEmpty && !_lookingFor.contains(tag)) {
      setState(() => _lookingFor.add(tag));
    }
  }


  // What the second category field holds on this board
  String get _categoryExtra => switch (_category) {
        'Erasmus' => _term,
        'Events' => _dateController.text.trim(),
        _ => '',
      };

  Future<void> _publish() async {
    if (!_formKey.currentState!.validate()) return;

    final user = context.read<AuthProvider>().user;
    final posts = context.read<PostProvider>();
    final messenger = ScaffoldMessenger.of(context);
    if (user == null) {
      messenger.showSnackBar(
        const SnackBar(content: Text('Log in again to publish a post.')),
      );
      return;
    }

    final old = widget.post;
    final post = Post(
      id: old?.id ?? '',
      type: _kind,
      category: _category,
      categoryField:
          _category == 'Startups & Projects' ? '' : _fieldController.text.trim(),
      categoryExtra: _categoryExtra,
      title: _titleController.text.trim(),
      description: _descriptionController.text.trim(),
      capacity: _kind == PostType.group ? _capacity : 0,
      tags: old?.tags ?? const [],
      lookingFor: List.of(_lookingFor),
      authorId: old?.authorId ?? user.uid,
      authorName: old?.authorName ?? user.name,
      createdAt: old?.createdAt ?? DateTime.now(),
    );

    final error =
        _isEditing ? await posts.updatePost(post) : await posts.addPost(post);
    if (!mounted) return;

    if (error != null) {
      messenger.showSnackBar(SnackBar(content: Text(error)));
      return;
    }

    if (_isEditing) {
      messenger.showSnackBar(const SnackBar(content: Text('Post updated')));
      Navigator.pop(context);
      return;
    }

    messenger.showSnackBar(
      SnackBar(content: Text('Posted to $_category')),
    );
    await showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Post published'),
        content: Text(
          'Your post is now live on the $_category board. '
          'You can edit it from My Posts.',
        ),
        actions: [
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Done'),
          ),
        ],
      ),
    );
    if (mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final isSaving = context.watch<PostProvider>().isSaving;

    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.close),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text(_isEditing ? 'Edit Post' : 'New Post'),
        centerTitle: true,
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: AppSpacing.screenPadding,
          children: [
            // The type is fixed once published: a group post has a group
            if (!_isEditing) ...[
              _label('Post type'),
              SegmentedButton<PostType>(
                showSelectedIcon: false,
                segments: const [
                  ButtonSegment(
                    value: PostType.group,
                    label: Text('Group seeking members',
                        style: TextStyle(fontSize: 12)),
                  ),
                  ButtonSegment(
                    value: PostType.person,
                    label: Text('Person seeking group',
                        style: TextStyle(fontSize: 12)),
                  ),
                ],
                selected: {_kind},
                onSelectionChanged: (selection) =>
                    setState(() => _kind = selection.first),
              ),
              const SizedBox(height: AppSpacing.md),
            ],


            _label('Category'),
            DropdownButtonFormField<String>(
              value: _category,
              decoration: _input(''),
              items: [
                for (final category in _categories)
                  DropdownMenuItem(value: category, child: Text(category)),
              ],
              onChanged: (value) => setState(() {
                _category = value ?? _category;
                _fieldController.clear();
              }),
            ),
            const SizedBox(height: AppSpacing.md),


            _categoryField(),
            if (_category != 'Startups & Projects')
              const SizedBox(height: AppSpacing.md),

            _label('Title'),
            TextFormField(
              controller: _titleController,
              decoration: _input('Give your post a short title'),
              validator: (value) {
                if (value == null || value.trim().isEmpty) {
                  return 'Title is required';
                }
                return null;
              },
            ),
            const SizedBox(height: AppSpacing.md),

            _label('Description'),
            TextFormField(
              controller: _descriptionController,
              decoration: _input('Describe the project, meeting times...'),
              maxLines: 3,
            ),
            const SizedBox(height: AppSpacing.md),

            if (_kind == PostType.group)
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text('Capacity (max members)',
                            style: TextStyle(fontWeight: FontWeight.w600)),
                        Text(
                          'Group posts only',
                          style: text.bodySmall
                              ?.copyWith(color: Theme.of(context).colorScheme.onSurfaceVariant),
                        ),
                      ],
                    ),
                  ),
                  IconButton.outlined(
                    onPressed: _capacity > _minCapacity
                        ? () => setState(() => _capacity--)
                        : null,
                    icon: const Icon(Icons.remove),
                  ),
                  SizedBox(
                    width: 40,
                    child: Text(
                      '$_capacity',
                      textAlign: TextAlign.center,
                      style: text.titleMedium,
                    ),
                  ),
                  IconButton.outlined(
                    onPressed: _capacity < 20
                        ? () => setState(() => _capacity++)
                        : null,
                    icon: const Icon(Icons.add),
                  ),
                ],
              )
            else
              Text(
                'Capacity hidden: person post',
                style: text.bodySmall?.copyWith(color: Theme.of(context).colorScheme.onSurfaceVariant),
              ),
            const SizedBox(height: AppSpacing.md),

            _label('Looking for'),
            Wrap(
              spacing: AppSpacing.xs,
              runSpacing: AppSpacing.xs,
              children: [
                for (final tag in _lookingFor)
                  InputChip(
                    label: Text(tag),
                    onDeleted: () => setState(() => _lookingFor.remove(tag)),
                  ),
                ActionChip(
                  avatar: const Icon(Icons.add, size: 16),
                  label: const Text('Add'),
                  onPressed: _addTag,
                ),
              ],
            ),
          ],
        ),
      ),

      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: AppSpacing.screenPadding,
          child: SizedBox(
            width: double.infinity,
            height: 48,
            child: ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: Theme.of(context).colorScheme.onSurface,
                foregroundColor: Theme.of(context).colorScheme.surface,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
              ),
              onPressed: isSaving ? null : _publish,
              child: isSaving
                  ? SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Theme.of(context).colorScheme.surface,
                      ),
                    )
                  : Text(_isEditing ? 'Save changes' : 'Publish'),
            ),
          ),
        ),
      ),
    );
  }
}