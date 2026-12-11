import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:sunite/providers/auth_provider.dart';
import 'package:sunite/screens/login/login_screen.dart';
import 'package:sunite/screens/main_shell.dart';

// Home if signed in, otherwise Login
class AuthGate extends StatelessWidget {
  const AuthGate({super.key});

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();

    if (!auth.isReady) {
      return const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      );
    }

    return auth.isSignedIn ? const MainShell() : const LoginScreen();
  }
}
