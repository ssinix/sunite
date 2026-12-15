import 'package:flutter/material.dart';
import 'package:sunite/data/sample_groups.dart';
import 'package:sunite/models/group.dart';
import 'package:sunite/widgets/user_avatar.dart';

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
          Tooltip(
            message: sampleUser(memberId).fullName,
            child: GestureDetector(
              onTap: onMemberTap == null ? null : () => onMemberTap!(memberId),
              child: UserAvatar(user: sampleUser(memberId), radius: radius),
            ),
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
