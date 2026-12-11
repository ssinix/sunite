import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:sunite/models/user_profile.dart';
import 'package:sunite/providers/profile_provider.dart';

// Shows a user's real name, loaded from users/{uid} through
// ProfileProvider, e.g. the author on a post card or the owner on a
// group card. Each profile is read once and then reused.
//
// Usage: AuthorName(userId: post.authorId)
// With showYear: "Elif Çamlıkaya · 3rd year"
class AuthorName extends StatelessWidget {
  final String userId;
  final bool showYear;
  final TextStyle? style;

  const AuthorName({
    super.key,
    required this.userId,
    this.showYear = false,
    this.style,
  });

  // "Elif Çamlıkaya", or "Elif Çamlıkaya · 3rd year"
  static String label(UserProfile profile, {bool showYear = false}) {
    final name = profile.fullName.isEmpty ? 'SUnite student' : profile.fullName;
    if (!showYear || profile.year.isEmpty) return name;
    return '$name · ${profile.year}';
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<UserProfile?>(
      future: context.read<ProfileProvider>().fetchUser(userId),
      builder: (context, snapshot) {
        final String text;
        if (snapshot.connectionState == ConnectionState.waiting) {
          text = '…';
        } else if (snapshot.hasError || snapshot.data == null) {
          text = 'SUnite student';
        } else {
          text = label(snapshot.data!, showYear: showYear);
        }
        return Text(
          text,
          style: style,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        );
      },
    );
  }
}
