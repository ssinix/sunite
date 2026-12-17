import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:sunite/models/post.dart';
import 'package:sunite/providers/post_provider.dart';
import 'package:sunite/screens/home/create_post.dart';
import 'package:sunite/screens/home/person_post_detail.dart';
import 'package:sunite/utils/app_spacing.dart';
import 'package:sunite/widgets/author_avatar.dart';
import 'package:sunite/widgets/empty_state.dart';

/// The scrolling list of post cards (goes inside Expanded on Home).
/// Reads the newest posts from PostProvider, which listens to Firestore.
class HomeLatestPosts extends StatelessWidget {
  const HomeLatestPosts({super.key});

  @override
  Widget build(BuildContext context) {
    final posts = context.watch<PostProvider>();

    if (posts.isLoadingLatest) {
      return const Center(child: CircularProgressIndicator());
    }
    if (posts.latestError != null) {
      return EmptyState(
        icon: Icons.cloud_off,
        title: 'Posts could not load',
        message: posts.latestError!,
        buttonLabel: 'Try again',
        onPressed: posts.retryLatest,
      );
    }
    if (posts.latestPosts.isEmpty) {
      return EmptyState(
        icon: Icons.post_add,
        title: 'No posts yet',
        message: 'Be the first to post a group or look for one.',
        buttonLabel: 'Create a post',
        onPressed: () => openCreatePost(context),
      );
    }

    return PostCardList(posts: posts.latestPosts);
  }
}

/// Post cards with room at the bottom for the + button
class PostCardList extends StatelessWidget {
  const PostCardList({super.key, required this.posts});

  final List<Post> posts;

  @override
  Widget build(BuildContext context) {
    return ListView.separated(
      padding: const EdgeInsets.only(bottom: 88), // room for the + button
      itemCount: posts.length,
      separatorBuilder: (context, index) =>
          const SizedBox(height: AppSpacing.sm),
      itemBuilder: (context, index) => HomePostCard(post: posts[index]),
    );
  }
}

/// Opens New Post like a form, from the bottom
void openCreatePost(BuildContext context, {String? category}) {
  Navigator.push(
    context,
    MaterialPageRoute(
      fullscreenDialog: true,
      builder: (context) => CreatePostScreen(initialCategory: category),
    ),
  );
}

/// Filled "GROUP" badge or outlined "PERSON" badge
class PostBadge extends StatelessWidget {
  const PostBadge({super.key, required this.isGroup});

  final bool isGroup;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding:
          const EdgeInsets.symmetric(horizontal: AppSpacing.sm, vertical: 2),
      decoration: BoxDecoration(
        color: isGroup ? Theme.of(context).colorScheme.onSurface : null,
        border: Border.all(color: Theme.of(context).colorScheme.onSurface),
        borderRadius: BorderRadius.circular(4),
      ),
      child: Text(
        isGroup ? 'GROUP' : 'PERSON',
        style: TextStyle(
          fontSize: 10,
          fontWeight: FontWeight.w800,
          color: isGroup ? Theme.of(context).colorScheme.surface : Theme.of(context).colorScheme.onSurface,
        ),
      ),
    );
  }
}

/// Small rounded tag like "Flutter"
class PostTag extends StatelessWidget {
  const PostTag({super.key, required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding:
          const EdgeInsets.symmetric(horizontal: AppSpacing.sm, vertical: 2),
      decoration: BoxDecoration(
        border: Border.all(color: Theme.of(context).colorScheme.outline),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(label, style: const TextStyle(fontSize: 11)),
    );
  }
}

class HomePostCard extends StatelessWidget {
  const HomePostCard({super.key, required this.post});

  final Post post;

  void _open(BuildContext context) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => PostDetailScreen(postId: post.id),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;

    return GestureDetector(
      onTap: () => _open(context),
      child: Container(
        padding: const EdgeInsets.all(AppSpacing.md),
        decoration: BoxDecoration(
          color: Theme.of(context).colorScheme.surfaceContainerLow,
          border: Border.all(color: Theme.of(context).colorScheme.outlineVariant),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                PostBadge(isGroup: post.isGroup),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: Text(
                    post.categoryLine,
                    style:
                        text.bodySmall?.copyWith(color: Theme.of(context).colorScheme.onSurfaceVariant),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.sm),
            Text(
              post.title,
              style: text.titleMedium?.copyWith(fontWeight: FontWeight.w600),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
            const SizedBox(height: AppSpacing.sm),
            Row(
              children: [
                Expanded(
                  child: Wrap(
                    spacing: AppSpacing.xs,
                    runSpacing: AppSpacing.xs,
                    children: [
                      for (final tag in post.lookingFor) PostTag(label: tag),
                    ],
                  ),
                ),
                if (post.isGroup && post.capacity > 0) ...[
                  const Icon(Icons.group_outlined, size: 16),
                  const SizedBox(width: AppSpacing.xs),
                  Text(
                    'max ${post.capacity}',
                    style:
                        text.labelMedium?.copyWith(fontWeight: FontWeight.w700),
                  ),
                ],
              ],
            ),
            if (!post.isGroup && post.authorName.isNotEmpty) ...[
              const SizedBox(height: AppSpacing.sm),
              Row(
                children: [
                  AuthorAvatar(
                    userId: post.authorId,
                    name: post.authorName,
                    radius: 10,
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(
                    child: Text(
                      post.authorName,
                      style: text.bodySmall,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }
}
