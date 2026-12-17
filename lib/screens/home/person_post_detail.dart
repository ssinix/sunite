import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:sunite/models/group.dart';
import 'package:sunite/models/post.dart';
import 'package:sunite/providers/group_provider.dart';
import 'package:sunite/providers/post_provider.dart';
import 'package:sunite/screens/group_detail/group_detail_screen.dart';
import 'package:sunite/screens/home/home_posts.dart';
import 'package:sunite/screens/my_groups/manage_group_screen.dart';
import 'package:sunite/screens/profile/other_profile_screen.dart';
import 'package:sunite/utils/app_spacing.dart';
import 'package:sunite/utils/group_action.dart';
import 'package:sunite/widgets/author_avatar.dart';

// 7. Post Detail: loads the post, its author and (for a group post) the
// current member count from Firestore through PostProvider. For a group
// post, the bottom button comes from its groups/{postId} document and the
// user's join requests in GroupProvider.
class PostDetailScreen extends StatefulWidget {
  const PostDetailScreen({super.key, required this.postId});

  final String postId;

  @override
  State<PostDetailScreen> createState() => _PostDetailScreenState();
}

class _PostDetailScreenState extends State<PostDetailScreen> {
  late final Stream<Post?> _post;
  late final Stream<int?> _members;
  // groups/{postId}: a group post's group has the same ID as the post
  late final Stream<Group?> _group;
  Future<PostAuthor?>? _author;
  String? _authorId;

  @override
  void initState() {
    super.initState();
    final posts = context.read<PostProvider>();
    _post = posts.watchPost(widget.postId);
    _members = posts.memberCount(widget.postId);
    _group = context.read<GroupProvider>().watchGroup(widget.postId);
  }

  // Loads the author once, the first time the post arrives
  Future<PostAuthor?> _authorFor(Post post) {
    if (_author == null || _authorId != post.authorId) {
      _authorId = post.authorId;
      _author = context.read<PostProvider>().getAuthor(post.authorId);
    }
    return _author!;
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<Post?>(
      stream: _post,
      builder: (context, snapshot) {
        final post = snapshot.data;
        final title = post == null ? 'Post' : (post.isGroup ? 'Group' : 'Post');

        Widget body;
        if (snapshot.hasError) {
          body = const _Message(
            icon: Icons.cloud_off,
            text: 'This post could not load. Check your connection and try again.',
          );
        } else if (snapshot.connectionState == ConnectionState.waiting) {
          body = const Center(child: CircularProgressIndicator());
        } else if (post == null) {
          body = const _Message(
            icon: Icons.delete_outline,
            text: 'This post was deleted.',
          );
        } else {
          body = _details(context, post);
        }

        return Scaffold(
          appBar: AppBar(title: Text(title), centerTitle: true),
          body: body,
          bottomNavigationBar: post == null
              ? null
              : SafeArea(
                  child: Padding(
                    padding: AppSpacing.screenPadding,
                    child: SizedBox(
                      width: double.infinity,
                      height: 48,
                      child: StreamBuilder<Group?>(
                        stream: _group,
                        builder: (context, group) =>
                            _bottomButton(context, post, group.data),
                      ),
                    ),
                  ),
                ),
        );
      },
    );
  }

  Widget _details(BuildContext context, Post post) {
    final text = Theme.of(context).textTheme;

    return ListView(
      padding: AppSpacing.screenPadding,
      children: [
        _authorCard(post),
        const SizedBox(height: AppSpacing.md),
        Row(
          children: [
            PostBadge(isGroup: post.isGroup),
            const SizedBox(width: AppSpacing.sm),
            Text(
              post.category,
              style: text.bodySmall?.copyWith(color: Theme.of(context).colorScheme.onSurfaceVariant),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.sm),
        Text(
          post.title,
          style: text.titleMedium?.copyWith(fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: AppSpacing.md),
        if (post.categoryField.isNotEmpty)
          _infoRow(post.categoryFieldLabel, post.categoryField),
        if (post.categoryExtra.isNotEmpty)
          _infoRow(post.categoryExtraLabel, post.categoryExtra),
        if (post.isGroup)
          StreamBuilder<int?>(
            stream: _members,
            builder: (context, snapshot) =>
                _capacity(post.capacity, snapshot.data ?? 1),
          ),
        const SizedBox(height: AppSpacing.lg),
        _sectionTitle('DESCRIPTION'),
        const SizedBox(height: AppSpacing.sm),
        Text(
          post.description.isEmpty ? 'No description yet.' : post.description,
          style: text.bodyMedium,
        ),
        if (post.lookingFor.isNotEmpty) ...[
          const SizedBox(height: AppSpacing.lg),
          _sectionTitle('LOOKING FOR'),
          const SizedBox(height: AppSpacing.sm),
          Wrap(
            spacing: AppSpacing.xs,
            runSpacing: AppSpacing.xs,
            children: [for (final tag in post.lookingFor) PostTag(label: tag)],
          ),
        ],
      ],
    );
  }

  // Author name from the post; year and major from users/{uid}
  Widget _authorCard(Post post) {
    final text = Theme.of(context).textTheme;
    return FutureBuilder<PostAuthor?>(
      future: _authorFor(post),
      builder: (context, snapshot) {
        final author = snapshot.data;
        final name = author != null && author.name.isNotEmpty
            ? author.name
            : (post.authorName.isEmpty ? 'SUnite student' : post.authorName);
        final details = snapshot.connectionState == ConnectionState.waiting
            ? 'Loading profile…'
            : (author?.details.isNotEmpty ?? false)
                ? author!.details
                : (post.isGroup ? 'Group owner' : 'Looking for a group');

        // Tapping the author also opens their profile
        return InkWell(
          onTap: () => _openProfile(post),
          borderRadius: BorderRadius.circular(12),
          child: Container(
            padding: const EdgeInsets.all(AppSpacing.md),
            decoration: BoxDecoration(
              border: Border.all(color: Theme.of(context).colorScheme.outlineVariant),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Row(
              children: [
                AuthorAvatar(userId: post.authorId, name: name, radius: 22),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        name,
                        style:
                            text.titleSmall?.copyWith(fontWeight: FontWeight.w700),
                      ),
                      Text(
                        details,
                        style:
                            text.bodySmall?.copyWith(color: Theme.of(context).colorScheme.onSurfaceVariant),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _capacity(int capacity, int members) {
    final max = capacity < 1 ? 1 : capacity;
    return Column(
      children: [
        _infoRow('Capacity', '$members/$max members'),
        const SizedBox(height: AppSpacing.xs),
        ClipRRect(
          borderRadius: BorderRadius.circular(4),
          child: LinearProgressIndicator(
            value: (members / max).clamp(0, 1).toDouble(),
            minHeight: 6,
            backgroundColor: Theme.of(context).colorScheme.surfaceContainerHighest,
            color: Theme.of(context).colorScheme.onSurface,
          ),
        ),
      ],
    );
  }

  Widget _sectionTitle(String label) {
    return Text(
      label,
      style: Theme.of(context).textTheme.labelMedium?.copyWith(
            fontWeight: FontWeight.w700,
            letterSpacing: 1,
            color: Theme.of(context).colorScheme.onSurfaceVariant,
          ),
    );
  }

  Widget _infoRow(String label, String value) {
    final text = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.xs),
      child: Row(
        children: [
          Text(label,
              style: text.bodyMedium?.copyWith(color: Theme.of(context).colorScheme.onSurfaceVariant)),
          const Spacer(),
          Text(value,
              style: text.bodyMedium?.copyWith(fontWeight: FontWeight.w700)),
        ],
      ),
    );
  }

  ButtonStyle get _filledButton => ElevatedButton.styleFrom(
        backgroundColor: Theme.of(context).colorScheme.onSurface,
        foregroundColor: Theme.of(context).colorScheme.surface,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
      );

  // O2: asks for confirmation, then sends the join request
  void _confirmJoin(Group group) {
    showDialog(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Request to join?'),
        content: Text(
          'Send a join request to "${group.title}"? '
          'The owner will see your profile and can accept or decline.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () {
              Navigator.pop(dialogContext);
              _sendRequest(group);
            },
            child: const Text('Send Request'),
          ),
        ],
      ),
    );
  }

  // Saves the request to joinRequests through GroupProvider. It then
  // shows up under My Groups > My Requests, and on the owner's Manage
  // Group.
  Future<void> _sendRequest(Group group) {
    final groups = context.read<GroupProvider>();
    return runGroupAction(
      context,
      () => groups.sendJoinRequest(group),
      done: 'Join request sent',
    );
  }

  // The owner manages the group, and a member can see or leave it, on the
  // same screens as in My Groups
  void _openGroup(Group group, {required bool isOwner}) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => isOwner
            ? ManageGroupScreen(group: group)
            : GroupDetailScreen(groupId: group.id),
      ),
    );
  }

  // 12. Other User's Profile for the post's author, loaded from Firestore
  void _openProfile(Post post) {
    if (post.authorId.isEmpty) return;
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => OtherProfileScreen(userId: post.authorId),
      ),
    );
  }

  Widget _bottomButton(BuildContext context, Post post, Group? group) {
    if (!post.isGroup) {
      return ElevatedButton(
        style: _filledButton,
        onPressed: () => _openProfile(post),
        child: const Text('View Profile'),
      );
    }

    // Still loading, or the group was deleted
    if (group == null) {
      return const ElevatedButton(
        onPressed: null,
        child: Text('Request to Join'),
      );
    }

    // watch, so the button changes as soon as the request is saved
    final groups = context.watch<GroupProvider>();
    if (group.isOwnedBy(groups.userId)) {
      return ElevatedButton(
        style: _filledButton,
        onPressed: () => _openGroup(group, isOwner: true),
        child: const Text('Manage Group'),
      );
    }
    if (group.hasMember(groups.userId)) {
      return ElevatedButton(
        style: _filledButton,
        onPressed: () => _openGroup(group, isOwner: false),
        child: const Text('View Group'),
      );
    }

    if (groups.hasPendingRequest(group.id)) {
      return OutlinedButton.icon(
        style: OutlinedButton.styleFrom(
          foregroundColor: Theme.of(context).colorScheme.onSurface,
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
        ),
        onPressed: null,
        icon: const Icon(Icons.schedule),
        label: const Text('Request pending'),
      );
    }

    if (group.isFull) {
      return const ElevatedButton(onPressed: null, child: Text('Group full'));
    }

    return ElevatedButton(
      style: _filledButton,
      onPressed: () => _confirmJoin(group),
      child: const Text('Request to Join'),
    );
  }
}

// A full-screen message for an error or a deleted post
class _Message extends StatelessWidget {
  const _Message({required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: AppSpacing.screenPadding,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 48, color: Theme.of(context).colorScheme.outline),
            const SizedBox(height: AppSpacing.md),
            Text(
              text,
              textAlign: TextAlign.center,
              style: Theme.of(context)
                  .textTheme
                  .bodyLarge
                  ?.copyWith(color: Theme.of(context).colorScheme.onSurfaceVariant),
            ),
          ],
        ),
      ),
    );
  }
}
