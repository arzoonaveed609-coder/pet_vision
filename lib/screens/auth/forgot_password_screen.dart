import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:pet_vision/theme/petvision_theme.dart';
import 'package:pet_vision/services/auth_service.dart';
import 'package:pet_vision/providers/auth_provider.dart' as pv_auth;
import 'package:pet_vision/screens/auth/auth_widgets.dart';

class ForgotPasswordScreen extends StatefulWidget {
  final String initialEmail;
  const ForgotPasswordScreen({super.key, this.initialEmail = ''});
  @override
  State<ForgotPasswordScreen> createState() => _ForgotPasswordScreenState();
}

class _ForgotPasswordScreenState extends State<ForgotPasswordScreen> {
  final _form = GlobalKey<FormState>();
  late final TextEditingController _email = TextEditingController(text: widget.initialEmail.trim());
  bool _sent = false;

  @override
  void dispose() { _email.dispose(); super.dispose(); }

  Future<void> _send() async {
    if (!_form.currentState!.validate()) return;
    try {
      await context.read<pv_auth.AuthProvider>().resetPassword(_email.text);
      if (mounted) setState(() => _sent = true);
    } on FirebaseAuthException catch (e) {
      authSnack(context, AuthService.message(e));
    } catch (e) {
      authSnack(context, 'Error: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    final busy = context.watch<pv_auth.AuthProvider>().isBusy;
    return AuthScaffold(
      showBack: true,
      child: _sent ? _sentView() : Form(
        key: _form,
        child: Column(children: [
          const Icon(Icons.mark_email_unread_outlined, size: 96, color: pvPurple),
          const SizedBox(height: 22),
          const Text('Forgot Password?', style: TextStyle(fontSize: 28, fontWeight: FontWeight.w900, color: Color(0xFF3B2A8F))),
          const SizedBox(height: 8),
          const Text("Enter your email address and we'll send you a reset link.", textAlign: TextAlign.center),
          const SizedBox(height: 24),
          TextFormField(
            controller: _email,
            keyboardType: TextInputType.emailAddress,
            decoration: authInput('Email Address', Icons.mail_outline),
            validator: (v) => v != null && v.trim().contains('@') ? null : 'Enter a valid email',
            onFieldSubmitted: (_) => _send(),
          ),
          const SizedBox(height: 18),
          AuthButton(label: 'Send Reset Link', onPressed: _send, busy: busy),
          const SizedBox(height: 10),
          TextButton(onPressed: () => Navigator.maybePop(context), child: const Text('Back to Login')),
        ]),
      ),
    );
  }

  Widget _sentView() => Column(children: [
    const Icon(Icons.mark_email_read_outlined, size: 96, color: pvGreen),
    const SizedBox(height: 22),
    const Text('Check your email', style: TextStyle(fontSize: 26, fontWeight: FontWeight.w900, color: Color(0xFF3B2A8F))),
    const SizedBox(height: 8),
    Text('We sent a password reset link to\n${_email.text.trim()}', textAlign: TextAlign.center),
    const SizedBox(height: 24),
    AuthButton(label: 'Back to Login', onPressed: () => Navigator.maybePop(context)),
    TextButton(onPressed: () => setState(() => _sent = false), child: const Text('Use a different email')),
  ]);
}
