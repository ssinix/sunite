import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:sunite/models/post.dart';
import 'package:sunite/models/user_profile.dart';
import 'package:sunite/providers/post_provider.dart';
import 'package:sunite/utils/app_spacing.dart';
import 'package:sunite/utils/app_text_styles.dart';
import 'package:sunite/widgets/user_avatar.dart';

// The profile layout shared by My Profile and Other User's Profile:
// photo and name, the Skills / Groups / Posts counts, skills and current
// groups. Screen-specific controls (Contact by e-mail, My Posts, Log Out)
// are passed in so each screen adds only what it needs.
class ProfileView extends StatefulWidget {
  final UserProfile profile;
  final Widget? belowHeader;
  final List<Widget> footer;
  final void Function(GroupMembership group) onGroupTap;

  // Tapping the photo; null makes it not tappable
  final VoidCallback? onPhotoTap;

  // Tapping the Posts count; null makes it not tappable
  final VoidCallback? onPostsTap;

  const ProfileView({
    super.key,
    required this.profile,
    required this.onGroupTap,
    this.onPhotoTap,
    this.onPostsTap,
    this.belowHeader,
    this.footer = const [],
  });

  @override
  State<ProfileView> createState() => _ProfileViewState();
}

class _ProfileViewState extends State<ProfileView> {
  // Tapping the Groups count scrolls down to this section
  final _groupsKey = GlobalKey();

  // The user's posts, only to count them; empty for sample profiles
  Stream<List<Post>>? _posts;

  @override
  void initState() {
    super.initState();
    _watchPosts();
  }

  @override
  void didUpdateWidget(ProfileView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.profile.uid != widget.profile.uid) _watchPosts();
  }

  void _watchPosts() {
    final uid = widget.profile.uid;
    _posts = uid.isEmpty ? null : context.read<PostProvider>().postsBy(uid);
  }

  void _showGroups() {
    final groups = _groupsKey.currentContext;
    if (groups == null) return;
    Scrollable.ensureVisible(
      groups,
      duration: const Duration(milliseconds: 300),
      curve: Curves.easeOut,
    );
  }

  @override
  Widget build(BuildContext context) {
    final profile = widget.profile;
    final colors = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    // "3rd year · Computer Science"; empty parts are left out
    final studies = [
      profile.year,
      profile.majors.join(', '),
    ].where((part) => part.isNotEmpty).join(' · ');

    return ListView(
      padding: AppSpacing.screenPadding,
      children: [
        // Photo next to the name, year, major and minor
        Row(
          children: [
            Semantics(
              button: widget.onPhotoTap != null,
              label: 'Profile photo',
              child: InkWell(
                onTap: widget.onPhotoTap,
                customBorder: const CircleBorder(),
                child: UserAvatar(user: profile, radius: 36),
              ),
            ),
            const SizedBox(width: AppSpacing.md),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    profile.fullName,
                    style: textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  if (studies.isNotEmpty)
                    Text(
                      studies,
                      style: textTheme.bodyMedium?.copyWith(
                        color: colors.onSurfaceVariant,
                      ),
                    ),
                  if (profile.minors.isNotEmpty)
                    Text(
                      'Minor: ${profile.minors.join(', ')}',
                      style: textTheme.bodyMedium?.copyWith(
                        color: colors.onSurfaceVariant,
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.md),

        // Skills / Groups / Posts counts
        Row(
          children: [
            Expanded(
              child: _CountTile(label: 'Skills', count: profile.skills.length),
            ),
            const SizedBox(width: AppSpacing.sm),
            Expanded(
              child: _CountTile(
                label: 'Groups',
                count: profile.currentGroups.length,
                onTap: profile.currentGroups.isEmpty ? null : _showGroups,
              ),
            ),
            const SizedBox(width: AppSpacing.sm),
            Expanded(
              child: StreamBuilder<List<Post>>(
                stream: _posts,
                builder: (context, snapshot) => _CountTile(
                  label: 'Posts',
                  // "–" while loading or if the posts can't be read
                  count: snapshot.data?.length,
                  onTap: widget.onPostsTap,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.md),

        // E-mail
        Row(
          children: [
            Icon(Icons.mail_outline, size: 16, color: colors.onSurfaceVariant),
            const SizedBox(width: AppSpacing.xs),
            // Flexible lets a long e-mail shrink with "…" instead of
            // overflowing on narrow phones or with a large font size
            Flexible(
              child: Text(
                profile.email,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: textTheme.bodyMedium?.copyWith(
                  color: colors.onSurfaceVariant,
                ),
              ),
            ),
          ],
        ),
        if (widget.belowHeader != null) ...[
          const SizedBox(height: AppSpacing.md),
          widget.belowHeader!,
        ],
        const SizedBox(height: AppSpacing.lg),

        // Skills
        const Text('SKILLS', style: AppTextStyles.sectionLabel),
        const SizedBox(height: AppSpacing.sm),
        if (profile.skills.isEmpty)
          Text('No skills added yet', style: textTheme.bodyMedium)
        else
          Wrap(
            spacing: AppSpacing.sm,
            runSpacing: AppSpacing.sm,
            children: [
              for (final skill in profile.skills) Chip(label: Text(skill)),
            ],
          ),
        const SizedBox(height: AppSpacing.lg),

        // Current groups; each one opens Group Detail
        Text(
          'CURRENT GROUPS',
          key: _groupsKey,
          style: AppTextStyles.sectionLabel,
        ),
        const SizedBox(height: AppSpacing.sm),
        if (profile.currentGroups.isEmpty)
          Text('Not in any groups yet', style: textTheme.bodyMedium)
        else
          for (final group in profile.currentGroups)
            Card(
              margin: const EdgeInsets.only(bottom: AppSpacing.sm),
              child: ListTile(
                title: Text(
                  group.groupName,
                  style: const TextStyle(fontWeight: FontWeight.w600),
                ),
                trailing: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      group.isOwner ? 'Owner' : 'Member',
                      style: TextStyle(color: colors.onSurfaceVariant),
                    ),
                    Icon(Icons.chevron_right, color: colors.onSurfaceVariant),
                  ],
                ),
                onTap: () => widget.onGroupTap(group),
              ),
            ),

        ...widget.footer,
      ],
    );
  }
}

// One number with its label, e.g. "3 / Skills"
class _CountTile extends StatelessWidget {
  final String label;
  final int? count;
  final VoidCallback? onTap;

  const _CountTile({required this.label, required this.count, this.onTap});

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    return Material(
      color: colors.surfaceContainerHighest,
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm + 2),
          child: Column(
            children: [
              Text(
                count?.toString() ?? '–',
                style: textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
              Text(
                label,
                style: textTheme.bodySmall?.copyWith(
                  color: colors.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
