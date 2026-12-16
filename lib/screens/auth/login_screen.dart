import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:pet_vision/theme/petvision_theme.dart';
import 'package:pet_vision/services/auth_service.dart';
import 'package:pet_vision/providers/auth_provider.dart' as pv_auth;

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});
  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _form = GlobalKey<FormState>();
  final _email = TextEditingController(), _password = TextEditingController();
  bool _login = true, _hide = true;

  @override
  void dispose() { _email.dispose(); _password.dispose(); super.dispose(); }

  void _show(String s) {
    if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(s)));
  }

  Future<void> _try(Future<void> Function() action, [String? success]) async {
    try {
      await action();
      if (success != null) _show(success);
    } on FirebaseAuthException catch (e) {
      _show(AuthService.message(e));
    } catch (e) {
      _show('Error: $e');
    }
  }

  void _submit() {
    if (!_form.currentState!.validate()) return;
    final auth = context.read<pv_auth.AuthProvider>();
    _try(() => _login ? auth.signIn(_email.text, _password.text)
        : auth.signUp(_email.text, _password.text));
  }

  void _reset() {
    if (_email.text.trim().isEmpty) return _show('Enter your email address first.');
    _try(() => context.read<pv_auth.AuthProvider>().resetPassword(_email.text),
        'Password reset email sent.');
  }

  @override
  Widget build(BuildContext context) {
    final busy = context.watch<pv_auth.AuthProvider>().isBusy;
    return Scaffold(
      body: SafeArea(child: Center(child: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 440),
          child: Form(key: _form, child: Column(children: [
            const Icon(Icons.pets, color: pvPurple, size: 72),
            const SizedBox(height: 12),
            Text(_login ? 'Welcome Back!' : 'Create Account',
                style: const TextStyle(fontSize: 28, fontWeight: FontWeight.w800, color: pvInk)),
            const SizedBox(height: 28),
            TextFormField(
              controller: _email,
              keyboardType: TextInputType.emailAddress,
              decoration: const InputDecoration(labelText: 'Email Address', prefixIcon: Icon(Icons.email_outlined)),
              validator: (v) => v != null && v.contains('@') ? null : 'Enter a valid email',
            ),
            const SizedBox(height: 14),
            TextFormField(
              controller: _password,
              obscureText: _hide,
              decoration: InputDecoration(
                labelText: 'Password',
                prefixIcon: const Icon(Icons.lock_outline),
                suffixIcon: IconButton(
                    icon: Icon(_hide ? Icons.visibility_off_outlined : Icons.visibility_outlined),
                    onPressed: () => setState(() => _hide = !_hide)),
              ),
              validator: (v) => (v?.length ?? 0) >= 6 ? null : 'At least 6 characters',
            ),
            const SizedBox(height: 20),
            SizedBox(width: double.infinity, child: ElevatedButton(
                onPressed: busy ? null : _submit,
                child: Text(busy ? 'Please wait…' : _login ? 'Login' : 'Create Account'))),
            if (_login) TextButton(onPressed: busy ? null : _reset, child: const Text('Forgot Password?')),
            TextButton(
                onPressed: busy ? null : () => setState(() => _login = !_login),
                child: Text(_login ? "Don't have an account? Sign Up" : 'Already have an account? Login')),
          ])),
        ),
      ))),
    );
  }
}
