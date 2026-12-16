import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:sunite/models/post.dart';
import 'package:sunite/providers/post_provider.dart';
import 'package:sunite/screens/home/home_posts.dart';
import 'package:sunite/services/board_filter_service.dart';
import 'package:sunite/utils/app_spacing.dart';
import 'package:sunite/widgets/empty_state.dart';

// 5. Board: one template for all four categories. Posts come from Firestore
// through PostProvider; search and the All / Groups / People filter run on
// the loaded list. The filter is remembered with Shared Preferences.
class BoardScreen extends StatefulWidget {
  const BoardScreen({super.key, required this.title});

  final String title; // the category, e.g. 'Course Groups'

  @override
  State<BoardScreen> createState() => _BoardScreenState();
}

class _BoardScreenState extends State<BoardScreen> {
  final _searchController = TextEditingController();
  String _query = '';

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  String get _searchHint => switch (widget.title) {
        'Course Groups' => 'Search title or course code',
        'Erasmus' => 'Search title or school',
        'Events' => 'Search title or event',
        _ => 'Search title',
      };

  // Title and the category field (course code, school or event) match
  List<Post> _visible(List<Post> posts, BoardFilter filter) {
    final query = _query.trim().toLowerCase();
    return posts.where((post) {
      if (filter == BoardFilter.groups && !post.isGroup) return false;
      if (filter == BoardFilter.people && post.isGroup) return false;
      if (query.isEmpty) return true;
      return post.title.toLowerCase().contains(query) ||
          post.categoryField.toLowerCase().contains(query);
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    final posts = context.watch<PostProvider>();
    final category = widget.title;
    final filter = posts.boardFilter;

    return Scaffold(
      appBar: AppBar(
        title: Text(category),
        centerTitle: true,
      ),
      body: Padding(
        padding: AppSpacing.screenPadding.copyWith(bottom: 0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            TextField(
              controller: _searchController,
              decoration: InputDecoration(
                hintText: _searchHint,
                prefixIcon: const Icon(Icons.search),
                isDense: true,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(24),
                ),
                suffixIcon: _query.isEmpty
                    ? null
                    : IconButton(
                        tooltip: 'Clear search',
                        icon: const Icon(Icons.close),
                        onPressed: () {
                          _searchController.clear();
                          setState(() => _query = '');
                        },
                      ),
              ),
              onChanged: (value) => setState(() => _query = value),
            ),
            const SizedBox(height: AppSpacing.sm),
            SegmentedButton<BoardFilter>(
              showSelectedIcon: false,
              segments: const [
                ButtonSegment(value: BoardFilter.all, label: Text('All')),
                ButtonSegment(value: BoardFilter.groups, label: Text('Groups')),
                ButtonSegment(value: BoardFilter.people, label: Text('People')),
              ],
              selected: {filter},
              onSelectionChanged: (selection) =>
                  posts.setBoardFilter(selection.first),
            ),
            const SizedBox(height: AppSpacing.sm),
            Expanded(child: _body(context, posts, category, filter)),
          ],
        ),
      ),
      floatingActionButton: FloatingActionButton(
        tooltip: 'New post',
        onPressed: () => openCreatePost(context, category: category),
        child: const Icon(Icons.add),
      ),
    );
  }

  Widget _body(
    BuildContext context,
    PostProvider posts,
    String category,
    BoardFilter filter,
  ) {
    if (posts.isLoadingBoard(category)) {
      return const Center(child: CircularProgressIndicator());
    }

    final error = posts.boardError(category);
    if (error != null) {
      return EmptyState(
        icon: Icons.cloud_off,
        title: 'Posts could not load',
        message: error,
        buttonLabel: 'Try again',
        onPressed: () => posts.retryBoard(category),
      );
    }

    final all = posts.postsIn(category);
    if (all.isEmpty) {
      return EmptyState(
        icon: Icons.post_add,
        title: 'No posts on this board yet',
        message: 'Start one and others will see it here.',
        buttonLabel: 'Create a post',
        onPressed: () => openCreatePost(context, category: category),
      );
    }

    final visible = _visible(all, filter);
    final text = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          '${visible.length} ${visible.length == 1 ? 'post' : 'posts'} · newest first',
          style: text.bodySmall?.copyWith(color: Theme.of(context).colorScheme.onSurfaceVariant),
        ),
        const SizedBox(height: AppSpacing.sm),
        Expanded(
          child: visible.isEmpty
              ? Center(
                  child: Text(
                    'No posts match your search or filter.',
                    style: text.bodyMedium
                        ?.copyWith(color: Theme.of(context).colorScheme.onSurfaceVariant),
                    textAlign: TextAlign.center,
                  ),
                )
              : PostCardList(posts: visible),
        ),
      ],
    );
  }
}
