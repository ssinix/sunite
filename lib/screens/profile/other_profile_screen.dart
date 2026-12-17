import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:sunite/models/user_profile.dart';
import 'package:sunite/providers/profile_provider.dart';
import 'package:sunite/screens/group_detail/group_detail_screen.dart';
import 'package:sunite/screens/profile/widgets/photo_dialog.dart';
import 'package:sunite/screens/profile/widgets/profile_view.dart';
import 'package:sunite/widgets/empty_state.dart';
import 'package:url_launcher/url_launcher.dart';

// 12. Other User's Profile: same layout as My Profile, without the
// owner-only controls. The SU e-mail is how students contact each other.
//
// Open it with the user's ID, and the profile is loaded from Firestore:
//   Navigator.push(context, MaterialPageRoute(
//     builder: (context) => OtherProfileScreen(userId: post.authorId)));
//
// Passing a profile instead also works. If it has a uid, the latest
// version is still loaded from Firestore; if not (sample data), it is
// shown as it is.
class OtherProfileScreen extends StatefulWidget {
  final String? userId;
  final UserProfile? profile;

  // Opens mailto: links; tests replace it, since they have no mail app
  @visibleForTesting
  static Future<bool> Function(Uri url) openUrl = launchUrl;

  const OtherProfileScreen({super.key, this.userId, this.profile})
    : assert(userId != null || profile != null);

  @override
  State<OtherProfileScreen> createState() => _OtherProfileScreenState();
}

class _OtherProfileScreenState extends State<OtherProfileScreen> {
  // Live users/{uid} updates; null when showing a profile without a uid
  Stream<UserProfile?>? _profileStream;

  String get _uid => widget.userId ?? widget.profile?.uid ?? '';

  @override
  void initState() {
    super.initState();
    _startLoading();
  }

  void _startLoading() {
    if (_uid.isEmpty) return;
    _profileStream = context.read<ProfileProvider>().watchUser(_uid);
  }

  // Opens the phone's mail app with the address filled in. If there is no
  // mail app, copies the address instead.
  Future<void> _contactByEmail(UserProfile profile) async {
    final mail = Uri(
      scheme: 'mailto',
      path: profile.email,
      query: 'subject=${Uri.encodeComponent('SUnite')}',
    );
    var opened = false;
    try {
      opened = await OtherProfileScreen.openUrl(mail);
    } catch (e) {
      debugPrint('Could not open the mail app: $e');
    }
    if (!opened) await _copyEmail(profile);
  }

  Future<void> _copyEmail(UserProfile profile) async {
    await Clipboard.setData(ClipboardData(text: profile.email));
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text('No mail app found, so ${profile.email} was copied'),
        ),
      );
  }

  @override
  Widget build(BuildContext context) {
    final stream = _profileStream;

    return Scaffold(
      appBar: AppBar(title: const Text('Profile')),
      body: stream == null
          ? _buildProfile(widget.profile!)
          : StreamBuilder<UserProfile?>(
              stream: stream,
              builder: (context, snapshot) {
                if (snapshot.hasError) {
                  return EmptyState(
                    icon: Icons.error_outline,
                    title: 'Couldn\'t load this profile',
                    message: 'Check your connection and try again.',
                    buttonLabel: 'Try again',
                    onPressed: () => setState(_startLoading),
                  );
                }
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }

                final profile = snapshot.data;
                if (profile == null) {
                  return EmptyState(
                    icon: Icons.person_off_outlined,
                    title: 'Profile not found',
                    message: 'This student hasn\'t set up a profile yet.',
                    buttonLabel: 'Go back',
                    onPressed: () => Navigator.pop(context),
                  );
                }
                return _buildProfile(profile);
              },
            ),
    );
  }

  Widget _buildProfile(UserProfile profile) {
    return ProfileView(
      profile: profile,
      belowHeader: SizedBox(
        width: double.infinity,
        child: OutlinedButton.icon(
          onPressed: () => _contactByEmail(profile),
          icon: const Icon(Icons.mail_outline),
          label: const Text('Contact by e-mail'),
        ),
      ),
      // Nothing to show bigger if this user has no photo
      onPhotoTap: profile.photoUrl == null
          ? null
          : () => showPhotoDialog(context, profile),
      onGroupTap: (group) {
        if (group.groupId.isEmpty) return;
        Navigator.of(context).push(
          MaterialPageRoute(
            builder: (context) => GroupDetailScreen(groupId: group.groupId),
          ),
        );
      },
    );
  }
}
