import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:pet_vision/theme/petvision_theme.dart';
import 'package:pet_vision/services/auth_service.dart';
import 'package:pet_vision/providers/auth_provider.dart' as pv_auth;
import 'package:pet_vision/screens/auth/auth_widgets.dart';
import 'package:pet_vision/screens/auth/signup_screen.dart';
import 'package:pet_vision/screens/auth/forgot_password_screen.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});
  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  static const _kRemember = 'pv_remember_me';
  static const _kEmail = 'pv_remembered_email';

  final _form = GlobalKey<FormState>();
  final _email = TextEditingController(), _password = TextEditingController();
  bool _hide = true, _remember = false;

  @override
  void initState() {
    super.initState();
    _loadRemembered();
  }

  Future<void> _loadRemembered() async {
    try {
      final p = await SharedPreferences.getInstance();
      if (p.getBool(_kRemember) == true && mounted) {
        setState(() {
          _remember = true;
          _email.text = p.getString(_kEmail) ?? '';
        });
      }
    } catch (_) {}
  }

  Future<void> _saveRemembered() async {
    try {
      final p = await SharedPreferences.getInstance();
      await p.setBool(_kRemember, _remember);
      if (_remember) {
        await p.setString(_kEmail, _email.text.trim());
      } else {
        await p.remove(_kEmail);
      }
    } catch (_) {}
  }

  @override
  void dispose() { _email.dispose(); _password.dispose(); super.dispose(); }

  Future<void> _try(Future<void> Function() action) async {
    try {
      await action();
    } on FirebaseAuthException catch (e) {
      if (!AuthService.isCancelled(e)) authSnack(context, AuthService.message(e));
    } catch (e) {
      authSnack(context, 'Error: $e');
    }
  }

  Future<void> _login() async {
    if (!_form.currentState!.validate()) return;
    final auth = context.read<pv_auth.AuthProvider>();
    await _try(() async {
      await auth.signIn(_email.text, _password.text);
      await _saveRemembered();
    });
  }

  Future<void> _google() => _try(() => context.read<pv_auth.AuthProvider>().signInWithGoogle());

  @override
  Widget build(BuildContext context) {
    final busy = context.watch<pv_auth.AuthProvider>().isBusy;
    return AuthScaffold(
      child: Form(
        key: _form,
        child: Column(children: [
          const AuthLogo(),
          const SizedBox(height: 10),
          const Text('PetVision', style: TextStyle(fontSize: 34, fontWeight: FontWeight.w900, color: Color(0xFF5B3FC4))),
          const SizedBox(height: 2),
          const Text('Smart Care. Healthy Paws.', style: TextStyle(color: pvInk)),
          const SizedBox(height: 22),
          const Text('Login', style: TextStyle(fontSize: 26, fontWeight: FontWeight.w800, color: pvInk)),
          const SizedBox(height: 18),
          TextFormField(
            controller: _email,
            keyboardType: TextInputType.emailAddress,
            autofillHints: const [AutofillHints.email],
            decoration: authInput('Email Address', Icons.mail_outline),
            validator: (v) => v != null && v.trim().contains('@') ? null : 'Enter a valid email',
          ),
          const SizedBox(height: 14),
          TextFormField(
            controller: _password,
            obscureText: _hide,
            autofillHints: const [AutofillHints.password],
            decoration: authInput('Password', Icons.lock_outline,
                suffix: IconButton(
                    icon: Icon(_hide ? Icons.visibility_off_outlined : Icons.visibility_outlined),
                    onPressed: () => setState(() => _hide = !_hide))),
            validator: (v) => (v?.length ?? 0) >= 6 ? null : 'At least 6 characters',
            onFieldSubmitted: (_) => _login(),
          ),
          const SizedBox(height: 6),
          Row(children: [
            Checkbox(
              value: _remember,
              activeColor: pvPurple,
              onChanged: (v) => setState(() => _remember = v ?? false),
            ),
            const Text('Remember Me'),
            const Spacer(),
            TextButton(
              onPressed: busy ? null : () => Navigator.push(context,
                  MaterialPageRoute(builder: (_) => ForgotPasswordScreen(initialEmail: _email.text))),
              child: const Text('Forgot Password?'),
            ),
          ]),
          const SizedBox(height: 6),
          AuthButton(label: 'Login', onPressed: _login, busy: busy),
          const SizedBox(height: 16),
          Row(children: const [
            Expanded(child: Divider()),
            Padding(padding: EdgeInsets.symmetric(horizontal: 12), child: Text('OR')),
            Expanded(child: Divider()),
          ]),
          const SizedBox(height: 16),
          SizedBox(
            width: double.infinity, height: 52,
            child: OutlinedButton(
              onPressed: busy ? null : _google,
              style: OutlinedButton.styleFrom(
                  backgroundColor: Colors.white, foregroundColor: pvInk,
                  side: const BorderSide(color: Color(0xFFDCD5EE)),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(26))),
              child: Row(mainAxisAlignment: MainAxisAlignment.center, children: const [
                Text('G', style: TextStyle(fontSize: 22, fontWeight: FontWeight.w900, color: Color(0xFF4285F4))),
                SizedBox(width: 10),
                Text('Continue with Google', style: TextStyle(fontWeight: FontWeight.w600)),
              ]),
            ),
          ),
          const SizedBox(height: 14),
          Row(mainAxisAlignment: MainAxisAlignment.center, children: [
            const Text("Don't have an account? "),
            GestureDetector(
              onTap: busy ? null : () => Navigator.push(context, MaterialPageRoute(builder: (_) => const SignupScreen())),
              child: const Text('Sign Up', style: TextStyle(color: pvPurple, fontWeight: FontWeight.w800)),
            ),
          ]),
        ]),
      ),
    );
  }
}
