import 'package:flutter/material.dart';
import 'package:sunite/models/user_profile.dart';
import 'package:sunite/utils/app_spacing.dart';
import 'package:sunite/widgets/user_avatar.dart';

// Shows a profile photo bigger, opened by tapping it on a profile.
// On the user's own profile (canEdit) it also has an "Add photo" or
// "Change photo" button; returns true if that button was tapped.
Future<bool> showPhotoDialog(
  BuildContext context,
  UserProfile profile, {
  bool canEdit = false,
}) async {
  final edit = await showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          UserAvatar(user: profile, radius: 110),
          const SizedBox(height: AppSpacing.md),
          Text(
            profile.photoUrl == null && canEdit
                ? 'You don\'t have a profile photo yet'
                : profile.fullName,
            textAlign: TextAlign.center,
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context, false),
          child: const Text('Close'),
        ),
        if (canEdit)
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(
              profile.photoUrl == null ? 'Add photo' : 'Change photo',
            ),
          ),
      ],
    ),
  );
  return edit ?? false;
}
