import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:pet_vision/theme/petvision_theme.dart';
import 'package:pet_vision/services/auth_service.dart';
import 'package:pet_vision/providers/auth_provider.dart' as pv_auth;
import 'package:pet_vision/screens/auth/auth_widgets.dart';

class SignupScreen extends StatefulWidget {
  const SignupScreen({super.key});
  @override
  State<SignupScreen> createState() => _SignupScreenState();
}

class _SignupScreenState extends State<SignupScreen> {
  final _form = GlobalKey<FormState>();
  final _name = TextEditingController(),
      _email = TextEditingController(),
      _password = TextEditingController(),
      _confirm = TextEditingController();
  bool _hide1 = true, _hide2 = true;

  @override
  void dispose() {
    _name.dispose(); _email.dispose(); _password.dispose(); _confirm.dispose();
    super.dispose();
  }

  Future<void> _signUp() async {
    if (!_form.currentState!.validate()) return;
    final auth = context.read<pv_auth.AuthProvider>();
    try {
      await auth.signUp(_email.text, _password.text, fullName: _name.text);
      // AuthGate switches to the next screen; close this pushed route.
      if (mounted) Navigator.of(context).popUntil((r) => r.isFirst);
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
      child: Form(
        key: _form,
        child: Column(children: [
          const AuthLogo(size: 78),
          const SizedBox(height: 12),
          const Text('Create Account', style: TextStyle(fontSize: 28, fontWeight: FontWeight.w900, color: Color(0xFF3B2A8F))),
          const SizedBox(height: 4),
          const Text('Join PetVision Today!', style: TextStyle(color: pvInk)),
          const SizedBox(height: 22),
          TextFormField(
            controller: _name,
            textCapitalization: TextCapitalization.words,
            decoration: authInput('Full Name', Icons.person),
            validator: (v) => (v?.trim().length ?? 0) >= 2 ? null : 'Enter your full name',
          ),
          const SizedBox(height: 12),
          TextFormField(
            controller: _email,
            keyboardType: TextInputType.emailAddress,
            decoration: authInput('Email Address', Icons.mail_outline),
            validator: (v) => v != null && v.trim().contains('@') ? null : 'Enter a valid email',
          ),
          const SizedBox(height: 12),
          TextFormField(
            controller: _password,
            obscureText: _hide1,
            decoration: authInput('Password', Icons.lock_outline,
                suffix: IconButton(
                    icon: Icon(_hide1 ? Icons.visibility_off_outlined : Icons.visibility_outlined),
                    onPressed: () => setState(() => _hide1 = !_hide1))),
            validator: (v) => (v?.length ?? 0) >= 6 ? null : 'At least 6 characters',
          ),
          const SizedBox(height: 12),
          TextFormField(
            controller: _confirm,
            obscureText: _hide2,
            decoration: authInput('Confirm Password', Icons.lock_outline,
                suffix: IconButton(
                    icon: Icon(_hide2 ? Icons.visibility_off_outlined : Icons.visibility_outlined),
                    onPressed: () => setState(() => _hide2 = !_hide2))),
            validator: (v) => v == _password.text ? null : 'Passwords do not match',
            onFieldSubmitted: (_) => _signUp(),
          ),
          const SizedBox(height: 22),
          AuthButton(label: 'Sign Up', onPressed: _signUp, busy: busy),
          const SizedBox(height: 16),
          Row(mainAxisAlignment: MainAxisAlignment.center, children: [
            const Text('Already have an account? '),
            GestureDetector(
              onTap: () => Navigator.maybePop(context),
              child: const Text('Login', style: TextStyle(color: pvPurple, fontWeight: FontWeight.w800)),
            ),
          ]),
        ]),
      ),
    );
  }
}
