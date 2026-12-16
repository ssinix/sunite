import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:sunite/firebase_options.dart';
import 'package:sunite/providers/auth_provider.dart';
import 'package:sunite/providers/post_provider.dart';
import 'package:sunite/screens/auth_gate.dart';
import 'package:sunite/services/auth_service.dart';
import 'package:sunite/services/board_filter_service.dart';
import 'package:sunite/services/post_service.dart';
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

  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider(
          create: (_) => AuthProvider(AuthService(), UserService()),
        ),
        ChangeNotifierProvider(
          create: (_) => PostProvider(PostService(), BoardFilterService()),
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
