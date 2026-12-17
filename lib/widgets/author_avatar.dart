import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:sunite/models/user_profile.dart';
import 'package:sunite/providers/profile_provider.dart';
import 'package:sunite/widgets/user_avatar.dart';

// A post author's profile photo, loaded from users/{uid} through
// ProfileProvider. Shows the initials of [name] while it loads, or if the
// author has no photo. Your own posts use your live profile, so a new
// photo shows up right away.
//
// Usage: AuthorAvatar(userId: post.authorId, name: post.authorName)
class AuthorAvatar extends StatelessWidget {
  final String userId;
  final String name;
  final double radius;

  const AuthorAvatar({
    super.key,
    required this.userId,
    required this.name,
    this.radius = 20,
  });

  @override
  Widget build(BuildContext context) {
    final profiles = context.watch<ProfileProvider>();
    final mine = profiles.profile;
    if (mine != null && mine.uid == userId) {
      return UserAvatar(user: mine, radius: radius);
    }

    final placeholder = UserProfile(
      uid: userId,
      fullName: name,
      email: '',
      year: '',
      majors: const [],
      minors: const [],
      skills: const [],
    );
    if (userId.isEmpty) return UserAvatar(user: placeholder, radius: radius);

    return FutureBuilder<UserProfile?>(
      future: profiles.fetchUser(userId),
      builder: (context, snapshot) {
        return UserAvatar(user: snapshot.data ?? placeholder, radius: radius);
      },
    );
  }
}
