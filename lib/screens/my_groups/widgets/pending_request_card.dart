import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:sunite/models/user_profile.dart';
import 'package:sunite/providers/profile_provider.dart';
import 'package:sunite/utils/app_spacing.dart';
import 'package:sunite/widgets/author_avatar.dart';
import 'package:sunite/widgets/author_name.dart';

// One join request on Manage Group: who sent it, plus Accept / Decline.
// The requester's name and details come from users/{uid} through
// ProfileProvider.
class PendingRequestCard extends StatelessWidget {
  final String userId; // the requester
  final bool canAccept; // false when the group is full
  final VoidCallback onAccept;
  final VoidCallback onDecline;
  final VoidCallback onTap; // opens the user's profile

  const PendingRequestCard({
    super.key,
    required this.userId,
    required this.canAccept,
    required this.onAccept,
    required this.onDecline,
    required this.onTap,
  });

  // "3rd year · Computer Science & Eng. · Flutter, UI design"
  String _details(UserProfile user) {
    final parts = [user.year, user.majors.join(', '), user.skills.join(', ')];
    return parts.where((part) => part.isNotEmpty).join(' · ');
  }

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.only(bottom: AppSpacing.sm),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.sm,
          0,
          AppSpacing.sm,
          AppSpacing.sm,
        ),
        child: Column(
          children: [
            FutureBuilder<UserProfile?>(
              future: context.read<ProfileProvider>().fetchUser(userId),
              builder: (context, snapshot) {
                final profile = snapshot.data;
                final loading =
                    snapshot.connectionState == ConnectionState.waiting;
                final name = profile == null ? '' : AuthorName.label(profile);
                return ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: AuthorAvatar(userId: userId, name: name),
                  title: Text(
                    loading ? '…' : (name.isEmpty ? 'SUnite student' : name),
                    style: const TextStyle(fontWeight: FontWeight.w600),
                  ),
                  subtitle: profile == null
                      ? null
                      : Text(
                          _details(profile),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                  onTap: onTap,
                );
              },
            ),
            Row(
              children: [
                Expanded(
                  child: FilledButton.icon(
                    // null disables the button
                    onPressed: canAccept ? onAccept : null,
                    icon: const Icon(Icons.check),
                    label: const Text('Accept'),
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: onDecline,
                    icon: const Icon(Icons.close),
                    label: const Text('Decline'),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
