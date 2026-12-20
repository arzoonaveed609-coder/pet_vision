
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'package:pet_vision/providers/auth_provider.dart' as pv_auth;
import 'package:pet_vision/providers/role_provider.dart';
import 'package:pet_vision/services/auth_service.dart';
import 'package:pet_vision/theme/petvision_theme.dart';

void _snack(BuildContext context, String message) {
  if (!context.mounted) return;

  ScaffoldMessenger.of(context).showSnackBar(
    SnackBar(content: Text(message)),
  );
}

// ---------------------------------------------------------
// ACCOUNT INFORMATION SCREEN
// ---------------------------------------------------------

class AccountInfoScreen extends StatefulWidget {
  const AccountInfoScreen({super.key});

  @override
  State<AccountInfoScreen> createState() => _AccountInfoScreenState();
}

class _AccountInfoScreenState extends State<AccountInfoScreen> {
  final User? user = FirebaseAuth.instance.currentUser;

  late final TextEditingController name =
  TextEditingController(
    text: FirebaseAuth.instance.currentUser?.displayName ?? '',
  );

  bool saving = false;

  @override
  void dispose() {
    name.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (name.text.trim().length < 2) {
      _snack(context, 'Enter your full name.');
      return;
    }

    setState(() => saving = true);

    try {
      await context
          .read<pv_auth.AuthProvider>()
          .updateDisplayName(name.text.trim());

      if (user != null) {
        await FirebaseFirestore.instance
            .collection('users')
            .doc(user!.uid)
            .set(
          {'fullName': name.text.trim()},
          SetOptions(merge: true),
        );
      }

      if (!mounted) return;

      _snack(context, 'Account information updated.');
      Navigator.of(context).pop();
    } catch (e) {
      _snack(context, 'Update failed: $e');
    } finally {
      if (mounted) {
        setState(() => saving = false);
      }
    }
  }

  void _openChangeRole() {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => const ChangeAccountRoleScreen(),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Account Information'),
      ),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          const Center(
            child: CircleAvatar(
              radius: 44,
              backgroundColor: pvLavender,
              child: Icon(
                Icons.person,
                size: 46,
                color: pvPurple,
              ),
            ),
          ),
          const SizedBox(height: 20),

          TextField(
            controller: name,
            textCapitalization: TextCapitalization.words,
            decoration: const InputDecoration(
              labelText: 'Full Name',
              prefixIcon: Icon(Icons.person_outline),
            ),
          ),

          const SizedBox(height: 14),

          TextFormField(
            initialValue: user?.email ?? '',
            enabled: false,
            decoration: const InputDecoration(
              labelText: 'Email Address',
              prefixIcon: Icon(Icons.mail_outline),
            ),
          ),

          const SizedBox(height: 18),

          Card(
            color: Colors.white,
            elevation: 0,
            child: ListTile(
              leading: const CircleAvatar(
                backgroundColor: pvLavender,
                child: Icon(
                  Icons.swap_horiz,
                  color: pvPurple,
                ),
              ),
              title: const Text(
                'Change Account Role',
                style: TextStyle(
                  fontWeight: FontWeight.w700,
                ),
              ),
              subtitle: const Text(
                'Switch between Pet Owner, Veterinarian or Pet Service Provider',
              ),
              trailing: const Icon(Icons.chevron_right),
              onTap: _openChangeRole,
            ),
          ),

          const SizedBox(height: 22),

          SizedBox(
            height: 52,
            child: ElevatedButton(
              onPressed: saving ? null : _save,
              child: saving
                  ? const SizedBox(
                height: 22,
                width: 22,
                child: CircularProgressIndicator(
                  strokeWidth: 2.4,
                  color: Colors.white,
                ),
              )
                  : const Text(
                'Save Changes',
                style: TextStyle(
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------
// CHANGE ACCOUNT ROLE SCREEN
// ---------------------------------------------------------

class ChangeAccountRoleScreen extends StatefulWidget {
  const ChangeAccountRoleScreen({super.key});

  @override
  State<ChangeAccountRoleScreen> createState() =>
      _ChangeAccountRoleScreenState();
}

class _ChangeAccountRoleScreenState
    extends State<ChangeAccountRoleScreen> {
  final User? _user = FirebaseAuth.instance.currentUser;

  final TextEditingController _name = TextEditingController();
  final TextEditingController _qualification =
  TextEditingController();
  final TextEditingController _experience =
  TextEditingController();
  final TextEditingController _clinic = TextEditingController();
  final TextEditingController _city = TextEditingController();
  final TextEditingController _business = TextEditingController();

  String _currentRole = '';
  String _newRole = 'pet_owner';

  bool _loading = true;
  bool _saving = false;

  static const Map<String, String> _roleLabels = {
    'pet_owner': 'Pet Owner',
    'veterinarian': 'Veterinarian',
    'service_provider': 'Pet Service Provider',
  };

  @override
  void initState() {
    super.initState();
    _loadProfile();
  }

  @override
  void dispose() {
    _name.dispose();
    _qualification.dispose();
    _experience.dispose();
    _clinic.dispose();
    _city.dispose();
    _business.dispose();
    super.dispose();
  }

  Future<void> _loadProfile() async {
    final user = _user;

    if (user == null) {
      if (mounted) {
        setState(() => _loading = false);
      }
      return;
    }

    try {
      final doc = await FirebaseFirestore.instance
          .collection('users')
          .doc(user.uid)
          .get();

      final data = doc.data() ?? <String, dynamic>{};

      if (!mounted) return;

      setState(() {
        _currentRole = (data['role'] ?? '').toString();

        _newRole = _roleLabels.containsKey(_currentRole)
            ? _currentRole
            : 'pet_owner';

        _name.text =
            (data['fullName'] ?? user.displayName ?? '').toString();

        _qualification.text =
            (data['qualification'] ?? '').toString();

        _experience.text =
            (data['experience'] ?? '').toString();

        _clinic.text =
            (data['clinicName'] ?? '').toString();

        _city.text =
            (data['city'] ?? '').toString();

        _business.text =
            (data['businessName'] ?? '').toString();

        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;

      setState(() => _loading = false);

      _snack(
        context,
        'Could not load account profile: $e',
      );
    }
  }

  Future<void> _changeRole() async {
    final user = _user;

    if (user == null) {
      _snack(context, 'Please sign in again.');
      return;
    }

    if (_newRole == _currentRole) {
      _snack(
        context,
        'You are already using this account role.',
      );
      return;
    }

    if (_name.text.trim().length < 2) {
      _snack(context, 'Please enter your full name.');
      return;
    }

    if (_newRole == 'veterinarian') {
      if (_qualification.text.trim().isEmpty ||
          _experience.text.trim().isEmpty) {
        _snack(
          context,
          'Enter your qualification and experience.',
        );
        return;
      }
    }

    if (_newRole == 'service_provider' &&
        _business.text.trim().isEmpty) {
      _snack(context, 'Enter your business name.');
      return;
    }

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('Confirm role change'),
          content: Text(
            'Change your account role from '
                '${_roleLabels[_currentRole] ?? 'Current role'} '
                'to ${_roleLabels[_newRole]}? '
                'If the new role requires verification, '
                'restricted features will remain pending until approval.',
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.of(dialogContext).pop(false);
              },
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () {
                Navigator.of(dialogContext).pop(true);
              },
              child: const Text('Confirm'),
            ),
          ],
        );
      },
    );

    if (confirmed != true || !mounted) return;

    setState(() => _saving = true);

    try {
      await context.read<RoleProvider>().saveRoleProfile(
        uid: user.uid,
        email: user.email ?? '',
        fullName: _name.text.trim(),
        role: _newRole,
        extra: {
          if (_newRole == 'veterinarian') ...{
            'qualification': _qualification.text.trim(),
            'experience': _experience.text.trim(),
            'clinicName': _clinic.text.trim(),
            'city': _city.text.trim(),
          },
          if (_newRole == 'service_provider')
            'businessName': _business.text.trim(),
        },
      );

      if (!mounted) return;

      _snack(
        context,
        _newRole == 'pet_owner'
            ? 'Account role changed successfully.'
            : 'Role updated. Verification may be required for full access.',
      );

      // RoleGate listens to the Firestore user document.
      // Return to the root so the correct dashboard can load.
      Navigator.of(context).popUntil((route) => route.isFirst);
    } catch (e) {
      _snack(context, 'Could not change account role: $e');
    } finally {
      if (mounted) {
        setState(() => _saving = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return Scaffold(
        appBar: AppBar(
          title: const Text('Change Account Role'),
        ),
        body: const Center(
          child: CircularProgressIndicator(
            color: pvPurple,
          ),
        ),
      );
    }

    if (_user == null) {
      return Scaffold(
        appBar: AppBar(
          title: const Text('Change Account Role'),
        ),
        body: const Center(
          child: Text('Please sign in to continue.'),
        ),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('Change Account Role'),
      ),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: pvLavender,
              borderRadius: BorderRadius.circular(18),
            ),
            child: const Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(
                  Icons.info_outline,
                  color: pvPurple,
                ),
                SizedBox(width: 12),
                Expanded(
                  child: Text(
                    'Your login account and existing pet records '
                        'will remain the same. Only your account role '
                        'and role-specific access will change.',
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 20),

          Text(
            'Current role: '
                '${_roleLabels[_currentRole] ?? 'Not set'}',
            style: const TextStyle(
              color: Colors.black54,
              fontWeight: FontWeight.w600,
            ),
          ),

          const SizedBox(height: 14),

          DropdownButtonFormField<String>(
            initialValue: _newRole,
            decoration: const InputDecoration(
              labelText: 'New account role',
              prefixIcon: Icon(Icons.badge_outlined),
            ),
            items: _roleLabels.entries.map((entry) {
              return DropdownMenuItem<String>(
                value: entry.key,
                child: Text(entry.value),
              );
            }).toList(),
            onChanged: _saving
                ? null
                : (value) {
              if (value != null) {
                setState(() => _newRole = value);
              }
            },
          ),

          const SizedBox(height: 18),

          TextField(
            controller: _name,
            textCapitalization: TextCapitalization.words,
            decoration: const InputDecoration(
              labelText: 'Full name',
              prefixIcon: Icon(Icons.person_outline),
            ),
          ),

          if (_newRole == 'veterinarian') ...[
            const SizedBox(height: 14),

            TextField(
              controller: _qualification,
              decoration: const InputDecoration(
                labelText: 'Qualification / License details',
                prefixIcon: Icon(Icons.school_outlined),
              ),
            ),

            const SizedBox(height: 14),

            TextField(
              controller: _experience,
              keyboardType: TextInputType.text,
              decoration: const InputDecoration(
                labelText: 'Years of experience',
                prefixIcon: Icon(Icons.work_outline),
              ),
            ),

            const SizedBox(height: 14),

            TextField(
              controller: _clinic,
              decoration: const InputDecoration(
                labelText: 'Clinic name (optional)',
                prefixIcon: Icon(Icons.local_hospital_outlined),
              ),
            ),

            const SizedBox(height: 14),

            TextField(
              controller: _city,
              decoration: const InputDecoration(
                labelText: 'City / Area (optional)',
                prefixIcon: Icon(Icons.location_city_outlined),
              ),
            ),
          ],

          if (_newRole == 'service_provider') ...[
            const SizedBox(height: 14),

            TextField(
              controller: _business,
              decoration: const InputDecoration(
                labelText: 'Business name',
                prefixIcon: Icon(Icons.business_outlined),
              ),
            ),
          ],

          const SizedBox(height: 24),

          SizedBox(
            height: 52,
            child: ElevatedButton(
              onPressed: _saving ? null : _changeRole,
              child: _saving
                  ? const SizedBox(
                height: 22,
                width: 22,
                child: CircularProgressIndicator(
                  strokeWidth: 2.2,
                  color: Colors.white,
                ),
              )
                  : const Text(
                'Confirm Role Change',
                style: TextStyle(
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------
// PRIVACY & SECURITY SCREEN
// ---------------------------------------------------------

class PrivacySecurityScreen extends StatelessWidget {
  const PrivacySecurityScreen({super.key});

  Future<void> _reset(BuildContext context) async {
    final email = FirebaseAuth.instance.currentUser?.email;

    if (email == null) {
      _snack(context, 'No email on this account.');
      return;
    }

    try {
      await context
          .read<pv_auth.AuthProvider>()
          .resetPassword(email);

      _snack(
        context,
        'Password reset link sent to $email',
      );
    } on FirebaseAuthException catch (e) {
      _snack(context, AuthService.message(e));
    } catch (e) {
      _snack(context, 'Error: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;

    final providers = user?.providerData
        .map(
          (p) => p.providerId == 'google.com'
          ? 'Google'
          : 'Email & password',
    )
        .toSet()
        .join(', ') ??
        '';

    return Scaffold(
      appBar: AppBar(
        title: const Text('Privacy & Security'),
      ),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Card(
            color: Colors.white,
            elevation: 0,
            child: ListTile(
              leading: const Icon(
                Icons.login,
                color: pvPurple,
              ),
              title: const Text('Sign-in method'),
              subtitle: Text(
                providers.isEmpty ? '—' : providers,
              ),
            ),
          ),

          Card(
            color: Colors.white,
            elevation: 0,
            child: ListTile(
              leading: const Icon(
                Icons.lock_reset,
                color: pvPurple,
              ),
              title: const Text('Change password'),
              subtitle: const Text(
                'We will email you a secure reset link',
              ),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => _reset(context),
            ),
          ),

          Card(
            color: Colors.white,
            elevation: 0,
            child: const Padding(
              padding: EdgeInsets.all(16),
              child: Text(
                'Your pets, photos and medical records are linked '
                    'to your account and are only visible to you and '
                    'the veterinarians you book.',
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------
// HELP & SUPPORT SCREEN
// ---------------------------------------------------------

class HelpSupportScreen extends StatelessWidget {
  const HelpSupportScreen({super.key});

  static const List<List<String>> faqs = [
    [
      'How do I add a pet?',
      'Open the My Pets tab (or Quick Access on Home) and tap '
          'Add New Pet. Upload a photo, fill in the details and tap Save Pet.',
    ],
    [
      'How do I edit or delete a pet?',
      'Open the pet profile. Use the pencil icon or Edit Profile to '
          'change details, and Delete Pet to remove the pet and its records.',
    ],
    [
      'How do I add a medical record?',
      'Go to the Health tab, tap Add Medical Record, choose the pet '
          'and record type, then attach a receipt or report if you have one.',
    ],
    [
      'I entered a record wrongly',
      'Open the record and choose Edit Record, or Submit Correction '
          'if it was added by a veterinarian.',
    ],
    [
      'I forgot my password',
      'On the login screen tap Forgot Password? and we will email '
          'you a reset link.',
    ],
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Help & Support'),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          ...faqs.map(
                (faq) => Card(
              color: Colors.white,
              elevation: 0,
              child: ExpansionTile(
                title: Text(
                  faq[0],
                  style: const TextStyle(
                    fontWeight: FontWeight.w700,
                  ),
                ),
                childrenPadding:
                const EdgeInsets.fromLTRB(16, 0, 16, 14),
                expandedCrossAxisAlignment:
                CrossAxisAlignment.start,
                children: [
                  Text(faq[1]),
                ],
              ),
            ),
          ),

          const SizedBox(height: 10),

          const Card(
            color: Colors.white,
            elevation: 0,
            child: ListTile(
              leading: Icon(
                Icons.mail_outline,
                color: pvPurple,
              ),
              title: Text('Still need help?'),
              subtitle: Text('Email support@petvision.app'),
            ),
          ),
        ],
      ),
    );
  }
}
