import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:sunite/models/group.dart';
import 'package:sunite/models/user_profile.dart';
import 'package:sunite/providers/profile_provider.dart';
import 'package:sunite/widgets/author_avatar.dart';
import 'package:sunite/widgets/author_name.dart';

// A group's members as small profile circles, plus an empty circle for
// each open spot (e.g. 3 photos + 2 empty circles for 3/5)
class MemberAvatars extends StatelessWidget {
  final Group group;
  final double radius;
  final WrapAlignment alignment;

  // Optional: called with the member's user ID when their circle is tapped
  final void Function(String memberId)? onMemberTap;

  const MemberAvatars({
    super.key,
    required this.group,
    this.radius = 20,
    this.alignment = WrapAlignment.start,
    this.onMemberTap,
  });

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final spacing = radius / 3;

    // Wrap moves circles to a new line if a big group doesn't fit
    return Wrap(
      alignment: alignment,
      spacing: spacing,
      runSpacing: spacing,
      children: [
        for (final memberId in group.memberIds)
          _MemberCircle(
            key: ValueKey(memberId),
            memberId: memberId,
            radius: radius,
            onTap: onMemberTap == null ? null : () => onMemberTap!(memberId),
          ),
        for (int i = group.memberCount; i < group.capacity; i++)
          Container(
            width: radius * 2,
            height: radius * 2,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(color: colors.outlineVariant, width: 1.5),
            ),
          ),
      ],
    );
  }
}

// One member's photo, with their name as the tooltip. Both come from
// users/{uid} through ProfileProvider, which reads each profile once.
class _MemberCircle extends StatelessWidget {
  final String memberId;
  final double radius;
  final VoidCallback? onTap;

  const _MemberCircle({
    super.key,
    required this.memberId,
    required this.radius,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<UserProfile?>(
      future: context.read<ProfileProvider>().fetchUser(memberId),
      builder: (context, snapshot) {
        final profile = snapshot.data;
        final name = profile == null ? '' : AuthorName.label(profile);
        return Tooltip(
          message: name.isEmpty ? 'SUnite student' : name,
          child: GestureDetector(
            onTap: onTap,
            child: AuthorAvatar(userId: memberId, name: name, radius: radius),
          ),
        );
      },
    );
  }
}
