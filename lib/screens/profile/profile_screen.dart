import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:sunite/models/user_profile.dart';
import 'package:sunite/providers/auth_provider.dart';
import 'package:sunite/providers/profile_provider.dart';
import 'package:sunite/providers/settings_provider.dart';
import 'package:sunite/screens/group_detail/group_detail_screen.dart';
import 'package:sunite/screens/profile/edit_profile_screen.dart';
import 'package:sunite/screens/profile/widgets/photo_dialog.dart';
import 'package:sunite/screens/profile/widgets/profile_view.dart';
import 'package:sunite/utils/app_spacing.dart';
import 'package:sunite/utils/snackbar_utils.dart';
import 'package:sunite/screens/profile/my_posts_screen.dart';
import 'package:sunite/widgets/empty_state.dart';

// 11. My Profile: the user's own profile as others see it, plus the
// owner-only controls: the gear (Edit Profile, photo, dark mode),
// My Posts and Log Out
class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  void _openMyPosts() {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (context) => const MyPostsScreen()),
    );
  }

  // Opens Edit Profile for the loaded profile
  Future<void> _openEditProfile(
    UserProfile profile, {
    bool isFirstTimeSetup = false,
  }) async {
    await Navigator.push<UserProfile>(
      context,
      MaterialPageRoute(
        builder: (context) => EditProfileScreen(
          profile: profile,
          isFirstTimeSetup: isFirstTimeSetup,
        ),
      ),
    );
  }

  // Shows the photo bigger; "Add photo" or "Change photo" there opens the
  // gallery, and the chosen photo is saved right away
  Future<void> _openPhoto(UserProfile profile) async {
    final edit = await showPhotoDialog(context, profile, canEdit: true);
    if (edit) await _changePhoto(profile);
  }

  // Opens the gallery and saves the chosen photo right away
  Future<void> _changePhoto(UserProfile profile) async {
    final provider = context.read<ProfileProvider>();
    try {
      final photo = await provider.pickPhoto();
      if (photo == null) return;
      await provider.save(profile.copyWith(photoUrl: photo));
      if (!mounted) return;
      showAppSnackBar(context, 'Profile photo saved');
    } on ProfileException catch (error) {
      if (!mounted) return;
      showAppSnackBar(context, 'Couldn\'t save your photo. $error');
    }
  }

  Future<void> _createMissingProfile(ProfileProvider provider) async {
    try {
      await provider.createMissingProfile();
    } on ProfileException catch (error) {
      if (!mounted) return;
      showAppSnackBar(context, 'Couldn\'t create your profile. $error');
    }
  }

  // Switches the theme at once and saves it for the next start
  Future<void> _setDarkMode(bool isDark) async {
    try {
      await context.read<SettingsProvider>().setDarkMode(isDark);
      if (!mounted) return;
      showAppSnackBar(
        context,
        isDark ? 'Dark mode turned on' : 'Light mode turned on',
      );
    } catch (_) {
      if (!mounted) return;
      showAppSnackBar(context, 'Couldn\'t save the theme setting');
    }
  }

  void _openGroup(GroupMembership group) {
    if (group.groupId.isEmpty) return;
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (context) => GroupDetailScreen(groupId: group.groupId),
      ),
    );
  }

  Future<void> _confirmLogOut() async {
    final logOut = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Log out?'),
        content: const Text('You will need to log in again to use SUnite.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Log Out'),
          ),
        ],
      ),
    );
    if (logOut != true || !mounted) return;

    final auth = context.read<AuthProvider>();
    final messenger = ScaffoldMessenger.of(context);

    // clear the back stack, then AuthGate shows Login
    Navigator.of(context).popUntil((route) => route.isFirst);
    await auth.signOut();

    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(const SnackBar(content: Text('You have been logged out')));
  }

  // The gear: Edit Profile, Change photo and the light/dark theme
  void _openSettings(UserProfile profile) {
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (sheetContext) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.edit_outlined),
              title: const Text('Edit Profile'),
              trailing: const Icon(Icons.chevron_right),
              onTap: () {
                Navigator.pop(sheetContext);
                _openEditProfile(profile);
              },
            ),
            ListTile(
              leading: const Icon(Icons.photo_camera_outlined),
              title: Text(
                profile.photoUrl == null ? 'Add photo' : 'Change photo',
              ),
              trailing: const Icon(Icons.chevron_right),
              onTap: () {
                Navigator.pop(sheetContext);
                _changePhoto(profile);
              },
            ),
            // Light/dark theme, saved with Shared Preferences
            SwitchListTile(
              secondary: const Icon(Icons.dark_mode_outlined),
              title: const Text('Dark mode'),
              value: sheetContext.watch<SettingsProvider>().isDarkMode,
              onChanged: _setDarkMode,
            ),
            const SizedBox(height: AppSpacing.sm),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    // Rebuilds whenever the profile in Firestore changes
    final provider = context.watch<ProfileProvider>();
    final profile = provider.profile;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Profile'),
        actions: [
          if (profile != null)
            IconButton(
              tooltip: 'Settings',
              icon: const Icon(Icons.settings_outlined),
              onPressed: () => _openSettings(profile),
            ),
        ],
      ),
      body: _buildBody(provider),
    );
  }

  // Loading, error, empty or the profile itself
  Widget _buildBody(ProfileProvider provider) {
    // Login is shown instead of this screen when nobody is signed in
    if (provider.isLoading || !provider.isSignedIn) {
      return const Center(child: CircularProgressIndicator());
    }

    if (provider.error != null) {
      return EmptyState(
        icon: Icons.error_outline,
        title: 'Couldn\'t load your profile',
        message: provider.error!,
        buttonLabel: 'Try again',
        onPressed: provider.retry,
      );
    }

    final profile = provider.profile;
    if (profile == null) {
      // Sign up creates users/{uid}; if that failed, create it here
      return EmptyState(
        icon: Icons.person_add_alt,
        title: 'Set up your profile',
        message: 'Your profile hasn\'t been created yet.',
        buttonLabel: 'Create profile',
        onPressed: () => _createMissingProfile(provider),
      );
    }

    return _buildProfile(profile, needsSetup: provider.needsSetup);
  }

  Widget _buildProfile(UserProfile profile, {required bool needsSetup}) {
    final colors = Theme.of(context).colorScheme;

    return ProfileView(
      profile: profile,
      // First-time setup: shown until year and majors are filled in
      belowHeader: needsSetup
          ? Card(
              child: ListTile(
                leading: const Icon(Icons.edit_note),
                title: const Text('Complete your profile'),
                subtitle: const Text(
                  'Add your year, majors and skills so other students '
                  'know who you are.',
                ),
                trailing: FilledButton(
                  onPressed: () =>
                      _openEditProfile(profile, isFirstTimeSetup: true),
                  child: const Text('Set up'),
                ),
              ),
            )
          : null,
      onGroupTap: _openGroup,
      onPhotoTap: () => _openPhoto(profile),
      onPostsTap: _openMyPosts,
      footer: [
        const SizedBox(height: AppSpacing.md),
        Card(
          margin: EdgeInsets.zero,
          child: ListTile(
            leading: const Icon(Icons.article_outlined),
            title: const Text('My Posts'),
            trailing: const Icon(Icons.chevron_right),
            onTap: _openMyPosts,
          ),
        ),
        const SizedBox(height: AppSpacing.lg),
        Center(
          child: TextButton.icon(
            onPressed: _confirmLogOut,
            icon: const Icon(Icons.logout),
            label: const Text('Log Out'),
            style: TextButton.styleFrom(foregroundColor: colors.error),
          ),
        ),
      ],
    );
  }
}
