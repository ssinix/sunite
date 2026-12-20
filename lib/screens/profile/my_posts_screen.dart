import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:sunite/models/post.dart';
import 'package:sunite/providers/post_provider.dart';
import 'package:sunite/screens/home/create_post.dart';
import 'package:sunite/screens/home/home_posts.dart';
import 'package:sunite/utils/app_spacing.dart';
import 'package:sunite/utils/dialog_utils.dart';
import 'package:sunite/utils/snackbar_utils.dart';
import 'package:sunite/widgets/empty_state.dart';

// 14. My Posts: the user's own posts, with Edit and Delete
class MyPostsScreen extends StatefulWidget {
  const MyPostsScreen({super.key});

  @override
  State<MyPostsScreen> createState() => _MyPostsScreenState();
}

class _MyPostsScreenState extends State<MyPostsScreen> {
  void _edit(Post post) {
    Navigator.push(
      context,
      MaterialPageRoute(
        fullscreenDialog: true,
        builder: (context) => CreatePostScreen(post: post),
      ),
    );
  }

  Future<void> _delete(Post post) async {
    final confirmed = await showConfirmDialog(
      context,
      title: 'Delete post?',
      message: post.isGroup
          ? '"${post.title}", its group and all join requests will be deleted.'
          : '"${post.title}" will be deleted.',
      confirmLabel: 'Delete',
    );
    if (!confirmed || !mounted) return;

    final error = await context.read<PostProvider>().deletePost(post);
    if (!mounted) return;
    showAppSnackBar(context, error ?? 'Post deleted');
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('My Posts'), centerTitle: true),
      body: _buildBody(context.watch<PostProvider>()),
    );
  }

  Widget _buildBody(PostProvider provider) {
    if (provider.isLoadingMine) {
      return const Center(child: CircularProgressIndicator());
    }
    if (provider.myPostsError != null) {
      return EmptyState(
        icon: Icons.cloud_off,
        title: 'Posts could not load',
        message: provider.myPostsError!,
        buttonLabel: 'Try again',
        onPressed: provider.retryMine,
      );
    }

    final posts = provider.myPosts;
    if (posts.isEmpty) {
      return EmptyState(
        icon: Icons.post_add,
        title: 'No posts yet',
        message: 'You have not created any posts yet.',
        buttonLabel: 'Create a post',
        onPressed: () => openCreatePost(context),
      );
    }

    return ListView(
      padding: AppSpacing.screenPadding,
      children: [
        Text(posts.length == 1 ? '1 post' : '${posts.length} posts'),
        for (final post in posts) ...[
          const SizedBox(height: AppSpacing.md),
          HomePostCard(post: post),
          Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              TextButton.icon(
                onPressed: provider.isSaving ? null : () => _edit(post),
                icon: const Icon(Icons.edit_outlined, size: 18),
                label: const Text('Edit'),
              ),
              TextButton.icon(
                onPressed: provider.isSaving ? null : () => _delete(post),
                icon: const Icon(Icons.delete_outline, size: 18),
                label: const Text('Delete'),
                style: TextButton.styleFrom(
                  foregroundColor: Theme.of(context).colorScheme.error,
                ),
              ),
            ],
          ),
        ],
      ],
    );
  }
}
