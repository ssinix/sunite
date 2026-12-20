import 'dart:math';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:sunite/models/auth_failure.dart';
import 'package:sunite/providers/auth_provider.dart';
import 'package:sunite/utils/snackbar_utils.dart';
import 'package:sunite/utils/validators.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();

  String? _emailError;
  String? _passwordError;

  @override
  void initState() {
    super.initState();
    _fillLastEmail();
  }

  Future<void> _fillLastEmail() async {
    final email = await context.read<AuthProvider>().loadLastEmail();
    if (mounted && _emailController.text.isEmpty) {
      _emailController.text = email;
    }
  }

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _logIn() async {
    final email = _emailController.text.trim();
    final password = _passwordController.text;

    setState(() {
      _emailError = validateSuEmail(email);
      _passwordError = password.isEmpty ? "Enter your password" : null;
    });
    if (_emailError != null || _passwordError != null) return;

    final auth = context.read<AuthProvider>();
    final messenger = ScaffoldMessenger.of(context);

    final success = await auth.signIn(email: email, password: password);

    if (success) {
      // AuthGate switches to Home
      messenger
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text("Logged in as $email")));
    } else if (mounted) {
      _showError(auth.error!);
    }
  }

  void _showError(AuthFailure error) {
    if (error.field == AuthField.none) {
      showAppSnackBar(context, error.message);
      return;
    }
    setState(() {
      if (error.field == AuthField.email) {
        _emailError = error.message;
      } else {
        _passwordError = error.message;
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final fieldWidth = min(MediaQuery.sizeOf(context).width * 0.8, 300.0);
    final isLoading = context.watch<AuthProvider>().isLoading;

    return Scaffold(
      body: Center(
        child: SingleChildScrollView(
          child: Column(
            children: [
              const AppLogo(size: 90),
              const SizedBox(height: 20),
              const Text("SUnite", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 30)),
              const Text("Find your group at Sabancı"),
              const SizedBox(height: 20),
              InputBox(
                title: "SU e-mail",
                controller: _emailController,
                placeholderValue: "name@sabanciuniv.edu",
                errorText: _emailError,
                width: fieldWidth,
              ),
              const SizedBox(height: 10),
              InputBox(
                title: "Password",
                controller: _passwordController,
                placeholderValue: "********",
                errorText: _passwordError,
                obscureText: true,
                width: fieldWidth,
              ),
              const SizedBox(height: 20),
              AuthSubmitButton(
                label: "Log In",
                onPressed: _logIn,
                isLoading: isLoading,
              ),
              const SizedBox(height: 10),
              TextButton(
                onPressed: () => Navigator.pushNamed(context, '/signup'),
                child: const Text("No account? Create account"),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class AppLogo extends StatelessWidget {
  final double size;

  const AppLogo({super.key, required this.size});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        border: Border.all(width: 3),
        borderRadius: BorderRadius.circular(size * 0.2),
      ),
      child: Text("SU", style: TextStyle(fontWeight: FontWeight.bold, fontSize: size * 0.35)),
    );
  }
}


// Log In / Create Account button, spinner while loading
class AuthSubmitButton extends StatelessWidget {
  final String label;
  final VoidCallback onPressed;
  final bool isLoading;

  const AuthSubmitButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.isLoading = false,
  });

  @override
  Widget build(BuildContext context) {
    return FilledButton(
      onPressed: isLoading ? null : onPressed,
      style: FilledButton.styleFrom(
        backgroundColor: Colors.black87,
        disabledBackgroundColor: Colors.black54,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
        minimumSize: const Size(200, 50),
      ),
      child: isLoading
          ? const SizedBox(
              width: 20,
              height: 20,
              child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
            )
          : Text(label),
    );
  }
}

class InputBox extends StatelessWidget {
  final String title;
  final TextEditingController controller;
  final String? placeholderValue;
  final String? errorText;
  final bool obscureText;
  final double? width;

  const InputBox({
    super.key,
    required this.title,
    required this.controller,
    this.placeholderValue,
    this.errorText,
    this.obscureText = false,
    this.width,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: width,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: const TextStyle(fontWeight: FontWeight.w800)),
          const SizedBox(height: 5),
          TextFormField(
            controller: controller,
            obscureText: obscureText,
            decoration: InputDecoration(
              hintText: placeholderValue,
              errorText: errorText,
              errorMaxLines: 2,
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: const BorderSide(width: 1.5, color: Colors.grey),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: const BorderSide(width: 2, color: Colors.grey),
              ),
              errorBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: const BorderSide(width: 1.5, color: Colors.red),
              ),
              focusedErrorBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: const BorderSide(width: 2, color: Colors.red),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
