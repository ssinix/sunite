import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:sunite/firebase_options.dart';
import 'package:sunite/providers/auth_provider.dart';
import 'package:sunite/providers/group_provider.dart';
import 'package:sunite/providers/post_provider.dart';
import 'package:sunite/providers/profile_provider.dart';
import 'package:sunite/providers/settings_provider.dart';
import 'package:sunite/screens/auth_gate.dart';
import 'package:sunite/services/auth_service.dart';
import 'package:sunite/services/board_filter_service.dart';
import 'package:sunite/services/group_service.dart';
import 'package:sunite/services/last_email_service.dart';
import 'package:sunite/services/post_service.dart';
import 'package:sunite/services/settings_service.dart';
import 'package:sunite/services/user_service.dart';
import 'package:sunite/utils/app_theme.dart';
import 'package:sunite/screens/login/create_account_screen.dart';

const useAuthEmulator = bool.fromEnvironment('USE_AUTH_EMULATOR');
const useFirestoreEmulator = bool.fromEnvironment('USE_FIRESTORE_EMULATOR');

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
  if (useAuthEmulator) {
    await AuthService.useEmulator();
  }
  if (useFirestoreEmulator) {
    PostService.useEmulator();
  }

  // Load the saved theme before the first frame, so the app doesn't
  // flash light before switching to dark
  final settings = SettingsProvider(SettingsService());
  await settings.load();

  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider(
          create: (_) =>
              AuthProvider(AuthService(), UserService(), LastEmailService()),
        ),
        // Follows the signed-in user from AuthProvider
        ChangeNotifierProxyProvider<AuthProvider, ProfileProvider>(
          create: (_) => ProfileProvider(UserService()),
          update: (_, auth, profiles) => profiles!..setUser(auth.user),
        ),
        ChangeNotifierProvider.value(value: settings),
        // Starts loading posts again when another user logs in
        ChangeNotifierProxyProvider<AuthProvider, PostProvider>(
          create: (_) => PostProvider(PostService(), BoardFilterService()),
          update: (_, auth, posts) => posts!..setUser(auth.user?.uid),
        ),
        // Loads the signed-in user's groups and join requests
        ChangeNotifierProxyProvider<AuthProvider, GroupProvider>(
          create: (_) => GroupProvider(GroupService()),
          update: (_, auth, groups) => groups!..setUser(auth.user),
        ),
      ],
      child: const SUniteApp(),
    ),
  );
}

class SUniteApp extends StatelessWidget {
  const SUniteApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'SUnite',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      darkTheme: AppTheme.dark,
      // Light or dark, as saved on My Profile
      themeMode: context.watch<SettingsProvider>().themeMode,
      home: const AuthGate(),
      routes: {
        '/signup': (context) => const CreateAccountScreen(),
      },
    );
  }
}
