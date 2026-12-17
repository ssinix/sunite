import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:sunite/models/group.dart';
import 'package:sunite/models/user_profile.dart';
import 'package:sunite/providers/group_provider.dart';
import 'package:sunite/providers/profile_provider.dart';
import 'package:sunite/screens/my_groups/manage_group_screen.dart';
import 'package:sunite/screens/profile/other_profile_screen.dart';
import 'package:sunite/utils/app_spacing.dart';
import 'package:sunite/utils/app_text_styles.dart';
import 'package:sunite/utils/dialog_utils.dart';
import 'package:sunite/utils/group_action.dart';
import 'package:sunite/widgets/author_avatar.dart';
import 'package:sunite/widgets/author_name.dart';
import 'package:sunite/widgets/info_row.dart';
import 'package:sunite/widgets/member_avatars.dart';
import 'package:sunite/widgets/status_label.dart';

// 6. Group Detail: everything about a group post. The bottom button
// depends on who is viewing: the owner, a member, someone with a pending
// request, or a visitor (who sees "Group full" when there is no spot).
//
// Open it with:
//   Navigator.push(context, MaterialPageRoute(
//     builder: (context) => GroupDetailScreen(groupId: someGroup.id)));
class GroupDetailScreen extends StatefulWidget {
  final String groupId;

  const GroupDetailScreen({super.key, required this.groupId});

  @override
  State<GroupDetailScreen> createState() => _GroupDetailScreenState();
}

class _GroupDetailScreenState extends State<GroupDetailScreen> {
  // Created once, so a rebuild doesn't start a new Firestore listener.
  // The screen listens to the group itself, because a visitor's groups
  // aren't in GroupProvider.
  late final Stream<Group?> _groupStream;

  @override
  void initState() {
    super.initState();
    _groupStream = context.read<GroupProvider>().watchGroup(widget.groupId);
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

  // O2: asks for confirmation, then sends a join request
  Future<void> _requestToJoin(Group group) async {
    final confirmed = await showConfirmDialog(
      context,
      title: 'Request to join?',
      message: 'Send a join request to ${group.title}? The owner will see '
          'your profile and can accept or decline.',
      confirmLabel: 'Send Request',
      isDestructive: false,
    );
    if (!confirmed || !mounted) return;

    final groups = context.read<GroupProvider>();
    await runGroupAction(
      context,
      () => groups.sendJoinRequest(group),
      done: 'Join request sent',
    );
  }

  Future<void> _leaveGroup(Group group) async {
    final confirmed = await showConfirmDialog(
      context,
      title: 'Leave this group?',
      message: 'Your spot will open up for others. To join again, you need '
          'to send a new request.',
      confirmLabel: 'Leave',
    );
    if (!confirmed || !mounted) return;

    final groups = context.read<GroupProvider>();
    await runGroupAction(
      context,
      () => groups.leaveGroup(group),
      done: 'You left ${group.title}',
    );
  }

  // Owner only. If the group is deleted there, this screen shows that.
  void _openManageGroup(Group group) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => ManageGroupScreen(group: group),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    // The user's requests and ID, for the action button
    final provider = context.watch<GroupProvider>();

    return StreamBuilder<Group?>(
      stream: _groupStream,
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return _buildPlaceholder(
            const Text('Could not load this group. Go back and try again.'),
          );
        }
        if (snapshot.connectionState == ConnectionState.waiting) {
          return _buildPlaceholder(const CircularProgressIndicator());
        }
        final group = snapshot.data;
        if (group == null) {
          return _buildPlaceholder(const Text('This group no longer exists'));
        }

        return Scaffold(
          appBar: AppBar(title: const Text('Group')),
          body: _buildDetails(group, provider.userId),
          // The action button stays at the bottom while the details scroll
          bottomNavigationBar: SafeArea(
            child: Padding(
              padding: AppSpacing.screenPadding,
              child: SizedBox(
                width: double.infinity,
                height: 48,
                child: _buildActionButton(
                  group,
                  userId: provider.userId,
                  hasPendingRequest: provider.hasPendingRequest(group.id),
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  // Loading, error and deleted states: only the app bar and one widget
  Widget _buildPlaceholder(Widget child) {
    return Scaffold(
      appBar: AppBar(title: const Text('Group')),
      body: Center(
        child: Padding(padding: AppSpacing.screenPadding, child: child),
      ),
    );
  }

  Widget _buildDetails(Group group, String userId) {
    final colors = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    return ListView(
      padding: AppSpacing.screenPadding,
      children: [
        // Post type, category and title
        Row(
          children: [
            StatusLabel(
              text: 'GROUP',
              color: colors.onSurface,
              textColor: colors.surface,
            ),
            const SizedBox(width: AppSpacing.sm),
            Expanded(
              child: Text(
                group.category,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: textTheme.bodySmall
                    ?.copyWith(color: colors.onSurfaceVariant),
              ),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.sm),
        Text(
          group.title,
          style: textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: AppSpacing.md),

        // The board's own field (e.g. course code) and capacity
        if (group.categoryDetailLabel.isNotEmpty)
          InfoRow(
            label: group.categoryDetailLabel,
            value: group.categoryDetail,
          ),
        InfoRow(
          label: 'Capacity',
          value: '${group.memberCount}/${group.capacity} members',
        ),
        const SizedBox(height: AppSpacing.xs),
        LinearProgressIndicator(
          value: group.memberCount / group.capacity,
          minHeight: 6,
        ),
        const SizedBox(height: AppSpacing.lg),

        const Text('DESCRIPTION', style: AppTextStyles.sectionLabel),
        const SizedBox(height: AppSpacing.sm),
        Text(
          group.description.isEmpty ? 'No description' : group.description,
          style: textTheme.bodyMedium,
        ),
        const SizedBox(height: AppSpacing.lg),

        const Text('LOOKING FOR', style: AppTextStyles.sectionLabel),
        const SizedBox(height: AppSpacing.sm),
        Wrap(
          spacing: AppSpacing.sm,
          runSpacing: AppSpacing.sm,
          children: [
            for (final tag in group.lookingFor) Chip(label: Text(tag)),
          ],
        ),
        const SizedBox(height: AppSpacing.lg),

        const Text('OWNER', style: AppTextStyles.sectionLabel),
        const SizedBox(height: AppSpacing.sm),
        Card(
          margin: EdgeInsets.zero,
          // The owner's name and details come from users/{ownerId}
          child: FutureBuilder<UserProfile?>(
            future: context.read<ProfileProvider>().fetchUser(group.ownerId),
            builder: (context, snapshot) {
              final owner = snapshot.data;
              final loading =
                  snapshot.connectionState == ConnectionState.waiting;
              final name = owner == null ? '' : AuthorName.label(owner);
              return ListTile(
                leading: AuthorAvatar(userId: group.ownerId, name: name),
                title: Text(
                  loading ? '…' : (name.isEmpty ? 'SUnite student' : name),
                  style: const TextStyle(fontWeight: FontWeight.w600),
                ),
                subtitle: owner == null ? null : Text(_userDetails(owner)),
                onTap: group.isOwnedBy(userId)
                    ? null
                    : () => _openProfile(group.ownerId),
              );
            },
          ),
        ),
        const SizedBox(height: AppSpacing.lg),

        // Members, plus an empty circle for each open spot
        Text(
          'MEMBERS (${group.memberCount})',
          style: AppTextStyles.sectionLabel,
        ),
        const SizedBox(height: AppSpacing.sm),
        MemberAvatars(
          group: group,
          // Tapping a member opens their profile (not your own)
          onMemberTap: (memberId) {
            if (memberId != userId) _openProfile(memberId);
          },
        ),
      ],
    );
  }

  // "4th year · Computer Science & Eng."
  String _userDetails(UserProfile user) {
    final parts = [user.year, user.majors.join(', ')];
    return parts.where((part) => part.isNotEmpty).join(' · ');
  }

  // The bottom button for each viewer (wireframe states 6a-6e)
  Widget _buildActionButton(
    Group group, {
    required String userId,
    required bool hasPendingRequest,
  }) {
    final colors = Theme.of(context).colorScheme;

    if (group.isOwnedBy(userId)) {
      return FilledButton(
        onPressed: () => _openManageGroup(group),
        child: const Text('Manage Group'),
      );
    }
    if (group.hasMember(userId)) {
      return OutlinedButton(
        onPressed: () => _leaveGroup(group),
        style: OutlinedButton.styleFrom(
          foregroundColor: colors.error,
          side: BorderSide(color: colors.error),
        ),
        child: const Text('Leave Group'),
      );
    }
    if (hasPendingRequest) {
      // null disables the button until the owner answers
      return OutlinedButton.icon(
        onPressed: null,
        icon: const Icon(Icons.schedule),
        label: const Text('Request pending'),
      );
    }
    if (group.isFull) {
      return const FilledButton(onPressed: null, child: Text('Group full'));
    }
    return FilledButton(
      onPressed: () => _requestToJoin(group),
      child: const Text('Request to Join'),
    );
  }
}
