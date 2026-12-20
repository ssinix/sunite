import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:sunite/providers/auth_provider.dart';
import 'package:sunite/screens/login/login_screen.dart'; // for AuthSubmitButton
import 'package:sunite/utils/snackbar_utils.dart';

// 3. Verify Email: opened on top of Home after Sign Up
class VerifyEmailScreen extends StatefulWidget {
  final String email;

  const VerifyEmailScreen({super.key, required this.email});

  @override
  State<VerifyEmailScreen> createState() => _VerifyEmailScreenState();
}

class _VerifyEmailScreenState extends State<VerifyEmailScreen> {
  bool _isSending = true;
  bool _isChecking = false;
  String? _sendError;

  @override
  void initState() {
    super.initState();
    _sendLink();
  }

  Future<void> _sendLink() async {
    final error = await context.read<AuthProvider>().sendVerificationEmail();
    if (!mounted) return;
    setState(() {
      _isSending = false;
      _sendError = error;
    });
  }

  Future<void> _resend() async {
    setState(() => _isSending = true);
    await _sendLink();
    if (!mounted) return;
    showAppSnackBar(context, _sendError ?? "Verification link sent");
  }

  Future<void> _check() async {
    setState(() => _isChecking = true);
    final problem = await context.read<AuthProvider>().checkEmailVerified();
    if (!mounted) return;
    setState(() => _isChecking = false);

    showAppSnackBar(context, problem ?? "E-mail verified");
    if (problem == null) _goHome();
  }

  void _goHome() => Navigator.popUntil(context, (route) => route.isFirst);

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final status = _isSending
        ? "Sending a link to"
        : _sendError == null
            ? "We sent a link to"
            : "We could not send a link to";

    return Scaffold(
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 32),
          child: Column(
            children: [
              const CircleAvatar(
                radius: 40,
                child: Icon(Icons.mail_outline, size: 36),
              ),
              const SizedBox(height: 20),
              const Text("Verify your e-mail", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 22)),
              const SizedBox(height: 10),
              Text(status),
              Text(widget.email, style: const TextStyle(fontWeight: FontWeight.bold)),
              const SizedBox(height: 10),
              Text(
                _sendError ?? "Open the link in your inbox, then come back and continue.",
                textAlign: TextAlign.center,
                style: _sendError == null ? null : TextStyle(color: colors.error),
              ),
              const SizedBox(height: 30),
              AuthSubmitButton(
                label: "I've verified",
                onPressed: _check,
                isLoading: _isChecking,
              ),
              const SizedBox(height: 10),
              TextButton(
                onPressed: _isSending ? null : _resend,
                child: const Text("Didn't get it? Resend link"),
              ),
              TextButton(
                onPressed: _goHome,
                child: const Text("Do this later"),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
