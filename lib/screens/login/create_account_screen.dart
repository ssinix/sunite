import 'dart:math';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:sunite/models/auth_failure.dart';
import 'package:sunite/providers/auth_provider.dart';
import 'package:sunite/screens/login/login_screen.dart'; // for InputBox, AppLogo and AuthSubmitButton
import 'package:sunite/screens/login/verify_email_screen.dart';
import 'package:sunite/utils/snackbar_utils.dart';
import 'package:sunite/utils/validators.dart';

class CreateAccountScreen extends StatefulWidget {
  const CreateAccountScreen({super.key});

  @override
  State<CreateAccountScreen> createState() => _CreateAccountScreenState();
}

class _CreateAccountScreenState extends State<CreateAccountScreen> {
  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmController = TextEditingController();

  String? _nameError;
  String? _emailError;
  String? _passwordError;
  String? _confirmError;

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    _confirmController.dispose();
    super.dispose();
  }

  Future<void> _createAccount() async {
    final name = _nameController.text.trim();
    final email = _emailController.text.trim();
    final password = _passwordController.text;

    setState(() {
      _nameError = name.isEmpty ? "Enter your name" : null;
      _emailError = validateSuEmail(email);
      _passwordError = password.isEmpty ? "Choose a password" : null;
      _confirmError = password == _confirmController.text
          ? null
          : "Passwords do not match";
    });
    if (_nameError != null ||
        _emailError != null ||
        _passwordError != null ||
        _confirmError != null) {
      return;
    }

    final auth = context.read<AuthProvider>();
    final navigator = Navigator.of(context);
    final messenger = ScaffoldMessenger.of(context);

    final success = await auth.signUp(name: name, email: email, password: password);

    if (success) {
      // back to AuthGate, which now shows Home, with Verify Email on top
      navigator.popUntil((route) => route.isFirst);
      navigator.push(
        MaterialPageRoute(builder: (context) => VerifyEmailScreen(email: email)),
      );
      messenger
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text("Account created. Welcome, $name!")));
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

      appBar: AppBar(title: const Text("Sign Up"), centerTitle: true),
      body: Center(
        child: SingleChildScrollView(
          child: Column(
            children: [
              const AppLogo(size: 60),
              const SizedBox(height: 10),
              const Text("Create your SUnite account", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 20)),
              const SizedBox(height: 20),
              InputBox(
                title: "Full name",
                controller: _nameController,
                placeholderValue: "Azra At",
                errorText: _nameError,
                width: fieldWidth,
              ),
              const SizedBox(height: 10),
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
              const SizedBox(height: 10),
              InputBox(
                title: "Confirm password",
                controller: _confirmController,
                placeholderValue: "********",
                errorText: _confirmError,
                obscureText: true,
                width: fieldWidth,
              ),
              const SizedBox(height: 20),
              AuthSubmitButton(
                label: "Create Account",
                onPressed: _createAccount,
                isLoading: isLoading,
              ),
              const SizedBox(height: 10),
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: const Text("Already have an account? Log in"),
              ),
            ],
          ),
        ),
      ),
    );
  }
}