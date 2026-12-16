import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:sunite/models/user_profile.dart';
import 'package:sunite/providers/profile_provider.dart';
import 'package:sunite/utils/app_spacing.dart';
import 'package:sunite/utils/snackbar_utils.dart';
import 'package:sunite/widgets/user_avatar.dart';

// 13. Edit Profile: edits the photo, year, majors, minors and
// skills.
//
// Normal use: opened from My Profile; Save returns the updated profile
// with Navigator.pop.
// First-time setup (isFirstTimeSetup: true): opened from the "Complete
// your profile" card on My Profile after sign up; the title is "Set up
// your profile" and the dialog says "Profile set up".
class EditProfileScreen extends StatefulWidget {
  final UserProfile profile;
  final bool isFirstTimeSetup;

  const EditProfileScreen({
    super.key,
    required this.profile,
    this.isFirstTimeSetup = false,
  });

  @override
  State<EditProfileScreen> createState() => _EditProfileScreenState();
}

class _EditProfileScreenState extends State<EditProfileScreen> {
  final _formKey = GlobalKey<FormState>();
  final _skillController = TextEditingController();

  String? _year;
  late List<String> _majors;
  late List<String> _minors;
  late List<String> _skills;
  String? _photoUrl;

  // Shown under Majors after the user taps Save with no major added
  bool _showMajorError = false;

  // True while the profile is being saved to Firestore
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    // Copy the lists so changes are not saved until the user taps Save
    final year = widget.profile.year;
    _year = yearOptions.contains(year) ? year : null;
    _majors = List.of(widget.profile.majors);
    _minors = List.of(widget.profile.minors);
    _skills = List.of(widget.profile.skills);
    _photoUrl = widget.profile.photoUrl;
  }

  @override
  void dispose() {
    _skillController.dispose();
    super.dispose();
  }

  // Adds an item if it's not empty and not already in the list
  void _addTo(List<String> list, String value) {
    final item = value.trim();
    if (item.isEmpty) return;
    final exists = list.any((e) => e.toLowerCase() == item.toLowerCase());
    if (exists) return;
    setState(() {
      list.add(item);
      _showMajorError = false;
    });
  }

  // Opens the "+ Add major / minor" dialog and adds what the user typed
  Future<void> _showAddDialog(String title, List<String> list) async {
    final value = await showDialog<String>(
      context: context,
      builder: (context) => _AddItemDialog(title: title),
    );
    if (value != null) _addTo(list, value);
  }

  // Opens the gallery and shows the chosen photo; Save stores it
  Future<void> _choosePhoto() async {
    try {
      final photo = await context.read<ProfileProvider>().pickPhoto();
      if (!mounted || photo == null) return;
      setState(() => _photoUrl = photo);
    } on ProfileException catch (error) {
      if (!mounted) return;
      showAppSnackBar(context, '$error');
    }
  }

  // The profile with the chosen photo, also used for the preview
  UserProfile get _profileWithPhoto => widget.profile.copyWith(
    photoUrl: _photoUrl,
    removePhoto: _photoUrl == null,
  );

  Future<void> _save() async {
    if (_saving) return;
    final formValid = _formKey.currentState!.validate();
    setState(() {
      _showMajorError = _majors.isEmpty;
    });
    if (!formValid || _majors.isEmpty) return;

    final updated = _profileWithPhoto.copyWith(
      year: _year,
      majors: _majors,
      minors: _minors,
      skills: _skills,
    );

    // Edit Profile form -> ProfileProvider.save -> UserService -> users/{uid}.
    // Sign up already created the document, so setup saves the same way.
    setState(() => _saving = true);
    try {
      await context.read<ProfileProvider>().save(updated);
    } on ProfileException catch (error) {
      if (!mounted) return;
      setState(() => _saving = false);
      showAppSnackBar(context, 'Couldn\'t save your profile. $error');
      return;
    }
    if (!mounted) return;
    setState(() => _saving = false);

    // Confirm the valid submission before leaving the form
    await showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (context) =>
          _ProfileSavedDialog(isFirstTimeSetup: widget.isFirstTimeSetup),
    );
    if (!mounted) return;

    // My Profile is already up to date: it listens to users/{uid}
    final messenger = ScaffoldMessenger.of(context);
    Navigator.pop(context, updated);
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(
            widget.isFirstTimeSetup ? 'Profile set up' : 'Profile saved',
          ),
        ),
      );
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final labelStyle = textTheme.labelLarge?.copyWith(
      fontWeight: FontWeight.w600,
    );

    return Scaffold(
      appBar: AppBar(
        title: Text(
          widget.isFirstTimeSetup ? 'Set up your profile' : 'Edit Profile',
        ),
        // No back arrow during first-time setup
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: AppSpacing.screenPadding,
          children: [
            // Avatar with name and e-mail (these can't be edited)
            Center(child: UserAvatar(user: _profileWithPhoto, radius: 36)),
            Wrap(
              alignment: WrapAlignment.center,
              children: [
                TextButton(
                  onPressed: _saving ? null : _choosePhoto,
                  child: Text(
                    _photoUrl == null ? 'Add photo' : 'Change photo',
                  ),
                ),
                if (_photoUrl != null)
                  TextButton(
                    onPressed: _saving
                        ? null
                        : () => setState(() => _photoUrl = null),
                    child: const Text('Remove photo'),
                  ),
              ],
            ),
            Text(
              '${widget.profile.fullName} · ${widget.profile.email}',
              textAlign: TextAlign.center,
              style: textTheme.bodySmall?.copyWith(
                color: colors.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: AppSpacing.lg),

            // Year of study
            Text('Year of study', style: labelStyle),
            const SizedBox(height: AppSpacing.sm),
            DropdownButtonFormField<String>(
              initialValue: _year,
              hint: const Text('Select your year'),
              decoration: const InputDecoration(border: OutlineInputBorder()),
              items: [
                for (final year in yearOptions)
                  DropdownMenuItem(value: year, child: Text(year)),
              ],
              onChanged: (value) => setState(() => _year = value),
              validator: (value) =>
                  value == null ? 'Please select your year' : null,
            ),
            const SizedBox(height: AppSpacing.md),

            // Majors
            Text('Majors', style: labelStyle),
            const SizedBox(height: AppSpacing.sm),
            _ChipList(
              items: _majors,
              addLabel: 'Add major',
              onRemove: (item) => setState(() => _majors.remove(item)),
              onAdd: () => _showAddDialog('Add major', _majors),
            ),
            if (_showMajorError)
              Padding(
                padding: const EdgeInsets.only(top: AppSpacing.xs),
                child: Text(
                  'Add at least one major',
                  style: textTheme.bodySmall?.copyWith(color: colors.error),
                ),
              ),
            const SizedBox(height: AppSpacing.md),

            // Minors
            Text('Minors', style: labelStyle),
            const SizedBox(height: AppSpacing.sm),
            _ChipList(
              items: _minors,
              addLabel: 'Add minor',
              onRemove: (item) => setState(() => _minors.remove(item)),
              onAdd: () => _showAddDialog('Add minor', _minors),
            ),
            const SizedBox(height: AppSpacing.md),

            // Skills: typed into the field and added with Enter or +
            Text('Skills', style: labelStyle),
            const SizedBox(height: AppSpacing.sm),
            _ChipList(
              items: _skills,
              onRemove: (item) => setState(() => _skills.remove(item)),
            ),
            const SizedBox(height: AppSpacing.sm),
            TextField(
              controller: _skillController,
              decoration: InputDecoration(
                hintText: 'Add a skill…',
                border: const OutlineInputBorder(),
                suffixIcon: IconButton(
                  tooltip: 'Add skill',
                  icon: const Icon(Icons.add),
                  onPressed: () {
                    _addTo(_skills, _skillController.text);
                    _skillController.clear();
                  },
                ),
              ),
              onSubmitted: (text) {
                _addTo(_skills, text);
                _skillController.clear();
              },
            ),
          ],
        ),
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: AppSpacing.screenPadding,
          child: FilledButton(
            onPressed: _saving ? null : _save,
            style: FilledButton.styleFrom(
              minimumSize: const Size.fromHeight(48),
            ),
            child: _saving
                ? const SizedBox.square(
                    dimension: 20,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Text('Save'),
          ),
        ),
      ),
    );
  }
}

// Shown after a valid Save, like the "Post published" dialog (O3).
// Done closes it; then Edit Profile goes back to My Profile.
class _ProfileSavedDialog extends StatelessWidget {
  final bool isFirstTimeSetup;

  const _ProfileSavedDialog({required this.isFirstTimeSetup});

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;

    return AlertDialog(
      icon: CircleAvatar(
        radius: 24,
        backgroundColor: colors.surfaceContainerHighest,
        child: Icon(Icons.check, color: colors.onSurface),
      ),
      title: Text(isFirstTimeSetup ? 'Profile set up' : 'Profile saved'),
      content: Text(
        isFirstTimeSetup
            ? 'Your profile is ready. You can now browse the boards and '
                  'join groups.'
            : 'Your changes are saved. Other students will see your '
                  'updated profile.',
        textAlign: TextAlign.center,
      ),
      actions: [
        SizedBox(
          width: double.infinity,
          child: FilledButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Done'),
          ),
        ),
      ],
    );
  }
}

// Small dialog with one text field, used for "+ Add major / minor".
// It owns its TextEditingController and disposes it in dispose(), which
// runs only after the closing animation ends. Disposing it right after
// showDialog returns crashed the app, because the TextField was still
// on screen while the dialog animated out.
class _AddItemDialog extends StatefulWidget {
  final String title;

  const _AddItemDialog({required this.title});

  @override
  State<_AddItemDialog> createState() => _AddItemDialogState();
}

class _AddItemDialogState extends State<_AddItemDialog> {
  final _controller = TextEditingController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(widget.title),
      content: TextField(
        controller: _controller,
        autofocus: true,
        textCapitalization: TextCapitalization.words,
        onSubmitted: (text) => Navigator.pop(context, text),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: () => Navigator.pop(context, _controller.text),
          child: const Text('Add'),
        ),
      ],
    );
  }
}

// Removable chips, plus an optional "+ Add" chip at the end
class _ChipList extends StatelessWidget {
  final List<String> items;
  final void Function(String item) onRemove;
  final String? addLabel;
  final VoidCallback? onAdd;

  const _ChipList({
    required this.items,
    required this.onRemove,
    this.addLabel,
    this.onAdd,
  });

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: AppSpacing.sm,
      runSpacing: AppSpacing.sm,
      children: [
        for (final item in items)
          InputChip(label: Text(item), onDeleted: () => onRemove(item)),
        if (onAdd != null)
          ActionChip(
            avatar: const Icon(Icons.add, size: 18),
            label: Text(addLabel ?? 'Add'),
            onPressed: onAdd,
          ),
      ],
    );
  }
}
