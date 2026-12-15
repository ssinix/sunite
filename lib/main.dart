import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:sunite/firebase_options.dart';
import 'package:sunite/providers/auth_provider.dart';
import 'package:sunite/providers/group_provider.dart';
import 'package:sunite/screens/auth_gate.dart';
import 'package:sunite/services/auth_service.dart';
import 'package:sunite/services/group_service.dart';
import 'package:sunite/services/user_service.dart';
import 'package:sunite/utils/app_theme.dart';
import 'package:sunite/screens/login/create_account_screen.dart';

const useAuthEmulator = bool.fromEnvironment('USE_AUTH_EMULATOR');

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
  if (useAuthEmulator) {
    await AuthService.useEmulator();
  }

  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider(
          create: (_) => AuthProvider(AuthService(), UserService()),
        ),
        // Follows the signed-in user from AuthProvider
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
      home: const AuthGate(),
      routes: {
        '/signup': (context) => const CreateAccountScreen(),
      },
    );
  }
}
