import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:sunite/models/group.dart';
import 'package:sunite/models/join_request.dart';
import 'package:sunite/providers/group_provider.dart';
import 'package:sunite/providers/post_provider.dart';
import 'package:sunite/providers/profile_provider.dart';
import 'package:sunite/screens/home/create_post.dart';
import 'package:sunite/screens/my_groups/widgets/pending_request_card.dart';
import 'package:sunite/screens/profile/other_profile_screen.dart';
import 'package:sunite/utils/app_spacing.dart';
import 'package:sunite/utils/app_text_styles.dart';
import 'package:sunite/utils/dialog_utils.dart';
import 'package:sunite/utils/group_action.dart';
import 'package:sunite/utils/snackbar_utils.dart';
import 'package:sunite/widgets/author_avatar.dart';
import 'package:sunite/widgets/author_name.dart';

// 10. Manage Group (owner only): capacity, pending join requests with
// Accept / Decline, the member list, and Edit Post / Delete Group
class ManageGroupScreen extends StatefulWidget {
  // The group as it was when the screen opened; the latest version
  // comes from GroupProvider
  final Group group;

  const ManageGroupScreen({super.key, required this.group});

  @override
  State<ManageGroupScreen> createState() => _ManageGroupScreenState();
}

class _ManageGroupScreenState extends State<ManageGroupScreen> {
  // True while Edit Post loads, so a second tap doesn't open it twice
  bool _isOpeningPost = false;

  // A user's real name for the SnackBars, from users/{uid}. The cards
  // on this screen have already loaded it, so this is usually instant.
  Future<String> _nameOf(String userId) async {
    try {
      final profile = await context.read<ProfileProvider>().fetchUser(userId);
      if (profile != null) return AuthorName.label(profile);
    } catch (error) {
      debugPrint('Could not load the name of $userId: $error');
    }
    return 'SUnite student';
  }

  Future<void> _accept(JoinRequest request) async {
    final groups = context.read<GroupProvider>();
    final name = await _nameOf(request.userId);
    if (!mounted) return;
    await runGroupAction(
      context,
      () => groups.acceptRequest(request),
      done: '$name joined the group',
    );
  }

  Future<void> _decline(JoinRequest request) async {
    final groups = context.read<GroupProvider>();
    final name = await _nameOf(request.userId);
    if (!mounted) return;
    await runGroupAction(
      context,
      () => groups.declineRequest(request),
      done: 'Declined $name\'s request',
    );
  }

  Future<void> _removeMember(Group group, String memberId) async {
    final groups = context.read<GroupProvider>();
    final name = await _nameOf(memberId);
    if (!mounted) return;
    await runGroupAction(
      context,
      () => groups.removeMember(group, memberId),
      done: '$name was removed from the group',
    );
  }

  // Other User's Profile loads the profile from Firestore by ID
  void _openProfile(String userId) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => OtherProfileScreen(userId: userId),
      ),
    );
  }

  // Loads the group's post, which has the same ID as the group, and opens
  // it in the Create Post form. Saving there updates the group too.
  Future<void> _openEditPost() async {
    if (_isOpeningPost) return;
    _isOpeningPost = true;
    final posts = context.read<PostProvider>();
    try {
      final post = await posts.watchPost(widget.group.id).first;
      if (!mounted) return;
      if (post == null) {
        showAppSnackBar(context, 'This group\'s post no longer exists');
        return;
      }
      Navigator.push(
        context,
        MaterialPageRoute(
          fullscreenDialog: true,
          builder: (context) => CreatePostScreen(post: post),
        ),
      );
    } catch (error) {
      debugPrint('Could not load the post to edit: $error');
      if (!mounted) return;
      showAppSnackBar(
        context,
        'Could not load the post. Check your connection and try again.',
      );
    } finally {
      _isOpeningPost = false;
    }
  }

  // Asks for confirmation, then deletes the group and goes back to My Groups
  Future<void> _deleteGroup(Group group) async {
    final confirmed = await showConfirmDialog(
      context,
      title: 'Delete this group?',
      message: 'This can\'t be undone. Its members and pending requests '
          'are removed too.',
      confirmLabel: 'Delete',
    );
    // Stop if the user cancelled, or if this screen closed in the meantime
    if (!confirmed || !mounted) return;

    final groups = context.read<GroupProvider>();
    final deleted = await runGroupAction(
      context,
      () => groups.deleteGroup(group),
      done: '"${group.title}" was deleted',
    );
    if (deleted && mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    // Falls back to the opened version while the screen closes after a delete
    final provider = context.watch<GroupProvider>();
    final group = provider.groupById(widget.group.id) ?? widget.group;
    final requests = provider.pendingRequestsFor(group.id);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Manage Group'),
        actions: [
          IconButton(
            tooltip: 'Edit Post',
            icon: const Icon(Icons.edit_outlined),
            onPressed: _openEditPost,
          ),
        ],
      ),
      body: ListView(
        padding: AppSpacing.screenPadding,
        children: [
          // Title and capacity
          Row(
            children: [
              Expanded(
                child: Text(
                  group.title,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: textTheme.titleLarge
                      ?.copyWith(fontWeight: FontWeight.w700),
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              Text(
                '${group.memberCount}/${group.capacity}',
                style: textTheme.titleMedium,
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          LinearProgressIndicator(
            value: group.memberCount / group.capacity,
            minHeight: 6,
          ),
          if (group.isFull) ...[
            const SizedBox(height: AppSpacing.xs),
            Text(
              'The group is full. Remove a member to accept new requests.',
              style: textTheme.bodySmall
                  ?.copyWith(color: colors.onSurfaceVariant),
            ),
          ],
          const SizedBox(height: AppSpacing.lg),

          // Pending requests
          Text(
            'PENDING REQUESTS (${requests.length})',
            style: AppTextStyles.sectionLabel,
          ),
          const SizedBox(height: AppSpacing.sm),
          if (requests.isEmpty)
            Text(
              'No pending requests',
              style: textTheme.bodyMedium
                  ?.copyWith(color: colors.onSurfaceVariant),
            )
          else
            for (final request in requests)
              PendingRequestCard(
                key: ValueKey(request.id),
                userId: request.userId,
                canAccept: !group.isFull,
                onAccept: () => _accept(request),
                onDecline: () => _decline(request),
                onTap: () => _openProfile(request.userId),
              ),
          const SizedBox(height: AppSpacing.lg),

          // Members; the owner (the current user) can't be removed
          Text(
            'MEMBERS (${group.memberCount})',
            style: AppTextStyles.sectionLabel,
          ),
          for (final memberId in group.memberIds)
            ListTile(
              key: ValueKey(memberId),
              contentPadding: EdgeInsets.zero,
              leading: AuthorAvatar(userId: memberId, name: ''),
              title: AuthorName(userId: memberId),
              subtitle: Text(
                group.isOwnedBy(memberId) ? 'Owner' : 'Member',
              ),
              trailing: group.isOwnedBy(memberId)
                  ? null
                  : TextButton(
                      onPressed: () => _removeMember(group, memberId),
                      style: TextButton.styleFrom(
                        foregroundColor: colors.error,
                      ),
                      child: const Text('Remove'),
                    ),
              onTap: group.isOwnedBy(memberId)
                  ? null
                  : () => _openProfile(memberId),
            ),
          const SizedBox(height: AppSpacing.lg),

          // Edit Post / Delete Group
          Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: _openEditPost,
                  child: const Text('Edit Post'),
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: FilledButton(
                  onPressed: () => _deleteGroup(group),
                  style: FilledButton.styleFrom(
                    backgroundColor: colors.error,
                    foregroundColor: colors.onError,
                  ),
                  child: const Text('Delete Group'),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
