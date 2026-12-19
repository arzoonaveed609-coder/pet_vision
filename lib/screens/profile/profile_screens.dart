import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:pet_vision/providers/auth_provider.dart' as pv_auth;
import 'package:pet_vision/services/auth_service.dart';
import 'package:pet_vision/theme/petvision_theme.dart';

void _snack(BuildContext c, String t) {
  if (c.mounted) ScaffoldMessenger.of(c).showSnackBar(SnackBar(content: Text(t)));
}

/// Edit display name (Firebase Auth + users/{uid}.fullName).
class AccountInfoScreen extends StatefulWidget {
  const AccountInfoScreen({super.key});
  @override
  State<AccountInfoScreen> createState() => _AccountInfoScreenState();
}

class _AccountInfoScreenState extends State<AccountInfoScreen> {
  final user = FirebaseAuth.instance.currentUser;
  late final name = TextEditingController(text: user?.displayName ?? '');
  bool saving = false;

  @override
  void dispose() { name.dispose(); super.dispose(); }

  Future<void> _save() async {
    if (name.text.trim().length < 2) return _snack(context, 'Enter your full name.');
    setState(() => saving = true);
    try {
      await context.read<pv_auth.AuthProvider>().updateDisplayName(name.text);
      if (user != null) {
        await FirebaseFirestore.instance
            .collection('users').doc(user!.uid)
            .set({'fullName': name.text.trim()}, SetOptions(merge: true));
      }
      if (!mounted) return;
      _snack(context, 'Account information updated.');
      Navigator.pop(context);
    } catch (e) {
      _snack(context, 'Update failed: $e');
    } finally {
      if (mounted) setState(() => saving = false);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Account Information')),
    body: ListView(padding: const EdgeInsets.all(20), children: [
      const Center(child: CircleAvatar(radius: 44, backgroundColor: pvLavender, child: Icon(Icons.person, size: 46, color: pvPurple))),
      const SizedBox(height: 20),
      TextField(controller: name, textCapitalization: TextCapitalization.words,
          decoration: const InputDecoration(labelText: 'Full Name', prefixIcon: Icon(Icons.person_outline))),
      const SizedBox(height: 14),
      TextFormField(
        initialValue: user?.email ?? '', enabled: false,
        decoration: const InputDecoration(labelText: 'Email Address', prefixIcon: Icon(Icons.mail_outline)),
      ),
      const SizedBox(height: 22),
      SizedBox(height: 52, child: ElevatedButton(
        onPressed: saving ? null : _save,
        child: saving
            ? const SizedBox(height: 22, width: 22, child: CircularProgressIndicator(strokeWidth: 2.4, color: Colors.white))
            : const Text('Save Changes', style: TextStyle(fontWeight: FontWeight.w700)),
      )),
    ]),
  );
}

/// Change password by emailing a reset link to the signed-in address.
class PrivacySecurityScreen extends StatelessWidget {
  const PrivacySecurityScreen({super.key});

  Future<void> _reset(BuildContext context) async {
    final email = FirebaseAuth.instance.currentUser?.email;
    if (email == null) return _snack(context, 'No email on this account.');
    try {
      await context.read<pv_auth.AuthProvider>().resetPassword(email);
      _snack(context, 'Password reset link sent to $email');
    } on FirebaseAuthException catch (e) {
      _snack(context, AuthService.message(e));
    } catch (e) {
      _snack(context, 'Error: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;
    final providers = user?.providerData.map((p) => p.providerId == 'google.com' ? 'Google' : 'Email & password').toSet().join(', ') ?? '';
    return Scaffold(
      appBar: AppBar(title: const Text('Privacy & Security')),
      body: ListView(padding: const EdgeInsets.all(20), children: [
        Card(color: Colors.white, elevation: 0, child: ListTile(
            leading: const Icon(Icons.login, color: pvPurple), title: const Text('Sign-in method'), subtitle: Text(providers.isEmpty ? '—' : providers))),
        Card(color: Colors.white, elevation: 0, child: ListTile(
            leading: const Icon(Icons.lock_reset, color: pvPurple),
            title: const Text('Change password'),
            subtitle: const Text('We will email you a secure reset link'),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => _reset(context))),
        Card(color: Colors.white, elevation: 0, child: const Padding(
            padding: EdgeInsets.all(16),
            child: Text('Your pets, photos and medical records are linked to your account and are only visible to you and the veterinarians you book.'))),
      ]),
    );
  }
}

class HelpSupportScreen extends StatelessWidget {
  const HelpSupportScreen({super.key});
  static const faqs = [
    ['How do I add a pet?', 'Open the My Pets tab (or Quick Access on Home) and tap Add New Pet. Upload a photo, fill in the details and tap Save Pet.'],
    ['How do I edit or delete a pet?', 'Open the pet profile. Use the pencil icon or Edit Profile to change details, and Delete Pet to remove the pet and its records.'],
    ['How do I add a medical record?', 'Go to the Health tab, tap Add Medical Record, choose the pet and record type, then attach a receipt or report if you have one.'],
    ['I entered a record wrongly', 'Open the record and choose Edit Record, or Submit Correction if it was added by a veterinarian.'],
    ['I forgot my password', 'On the login screen tap Forgot Password? and we will email you a reset link.'],
  ];

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Help & Support')),
    body: ListView(padding: const EdgeInsets.all(16), children: [
      ...faqs.map((f) => Card(
        color: Colors.white, elevation: 0,
        child: ExpansionTile(
          title: Text(f[0], style: const TextStyle(fontWeight: FontWeight.w700)),
          childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 14),
          expandedCrossAxisAlignment: CrossAxisAlignment.start,
          children: [Text(f[1])],
        ),
      )),
      const SizedBox(height: 10),
      const Card(color: Colors.white, elevation: 0, child: ListTile(
          leading: Icon(Icons.mail_outline, color: pvPurple),
          title: Text('Still need help?'),
          subtitle: Text('Email support@petvision.app'))),
    ]),
  );
}
