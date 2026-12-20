
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'package:pet_vision/main.dart' show PetVisionShell;
import 'package:pet_vision/providers/role_provider.dart';
import 'package:pet_vision/providers/auth_provider.dart' as pv_auth;
import 'package:pet_vision/theme/petvision_theme.dart';
import 'package:pet_vision/services/location_service.dart';

import 'package:pet_vision/screens/vaterinarian/vaterinarian_dashboard.dart';
import 'package:pet_vision/screens/service_provider/service_provider_dashboard.dart';
import 'package:pet_vision/screens/admin/admin_dashboard.dart';

// ======================================================
// ROLE SETUP SCREEN
// ======================================================

class RoleSetupScreen extends StatefulWidget {
  final User user;
  final Map<String, dynamic>? existingProfile;
  final VoidCallback? onCompleted;

  const RoleSetupScreen({
    super.key,
    required this.user,
    this.existingProfile,
    this.onCompleted,
  });

  @override
  State<RoleSetupScreen> createState() =>
      _RoleSetupScreenState();
}

class _RoleSetupScreenState extends State<RoleSetupScreen> {
  final _name = TextEditingController();
  final _qualification = TextEditingController();
  final _experience = TextEditingController();
  final _business = TextEditingController();
  final _clinic = TextEditingController();
  final _city = TextEditingController();

  double? _lat;
  double? _lng;

  bool _locating = false;
  bool _saving = false;

  String _role = 'pet_owner';

  @override
  void initState() {
    super.initState();

    final profile = widget.existingProfile ?? {};

    _name.text = (
        profile['fullName'] ??
            widget.user.displayName ??
            ''
    ).toString();

    final savedRole = profile['role']
        ?.toString()
        .trim()
        .toLowerCase();

    if ([
      'pet_owner',
      'veterinarian',
      'service_provider',
    ].contains(savedRole)) {
      _role = savedRole!;
    }

    _qualification.text =
        (profile['qualification'] ?? '').toString();

    _experience.text =
        (profile['experience'] ?? '').toString();

    _business.text =
        (profile['businessName'] ?? '').toString();

    _clinic.text =
        (profile['clinicName'] ?? '').toString();

    _city.text =
        (profile['city'] ?? '').toString();

    _lat = (profile['latitude'] as num?)?.toDouble();
    _lng = (profile['longitude'] as num?)?.toDouble();
  }

  @override
  void dispose() {
    _name.dispose();
    _qualification.dispose();
    _experience.dispose();
    _business.dispose();
    _clinic.dispose();
    _city.dispose();
    super.dispose();
  }

  void _show(String message) {
    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  // ====================================================
  // SAVE ROLE PROFILE
  // ====================================================

  Future<void> _save() async {
    FocusScope.of(context).unfocus();

    if (_saving) return;

    if (_name.text.trim().isEmpty) {
      _show('Please enter your full name.');
      return;
    }

    if (_role == 'veterinarian') {
      if (_qualification.text.trim().isEmpty ||
          _experience.text.trim().isEmpty) {
        _show('Enter your qualification and experience.');
        return;
      }
    }

    if (_role == 'service_provider' &&
        _business.text.trim().isEmpty) {
      _show('Enter your business name.');
      return;
    }

    setState(() => _saving = true);

    try {
      await context.read<RoleProvider>().saveRoleProfile(
        uid: widget.user.uid,
        email: widget.user.email ?? '',
        fullName: _name.text.trim(),
        role: _role,
        extra: {
          if (_role == 'veterinarian') ...{
            'qualification': _qualification.text.trim(),
            'experience': _experience.text.trim(),
            'clinicName': _clinic.text.trim(),
            'city': _city.text.trim(),

            if (_lat != null)
              'latitude': _lat,

            if (_lng != null)
              'longitude': _lng,
          },

          if (_role == 'service_provider')
            'businessName': _business.text.trim(),
        },
      );

      if (!mounted) return;

      _show('Profile saved successfully.');

      widget.onCompleted?.call();

      // RoleGate StreamBuilder automatically detects
      // the updated Firestore profile and opens dashboard.

    } catch (e) {
      _show('Could not save profile: $e');
    } finally {
      if (mounted) {
        setState(() => _saving = false);
      }
    }
  }

  // ====================================================
  // CAPTURE CLINIC LOCATION
  // ====================================================

  Future<void> _captureLocation() async {
    if (_locating) return;

    setState(() => _locating = true);

    try {
      final result = await LocationService.current();

      if (!mounted) return;

      setState(() {
        _lat = result.lat;
        _lng = result.lng;
      });

      if (_city.text.trim().isEmpty &&
          result.label != 'Current location') {
        _city.text = result.label;
      }

      _show('Clinic location saved.');

    } on LocationException catch (e) {
      _show(e.message);
    } catch (e) {
      _show('Could not get location: $e');
    } finally {
      if (mounted) {
        setState(() => _locating = false);
      }
    }
  }

  // ====================================================
  // SIGN OUT
  // ====================================================

  Future<void> _signOut() async {
    if (_saving) return;

    try {
      await context
          .read<pv_auth.AuthProvider>()
          .signOut();

    } catch (e) {
      _show('Sign out failed: $e');
    }
  }

  // ====================================================
  // INPUT DECORATION
  // ====================================================

  InputDecoration _decoration(
      String label,
      IconData icon,
      ) {
    return InputDecoration(
      labelText: label,
      prefixIcon: Icon(icon),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
      ),
    );
  }

  // ====================================================
  // BUILD ROLE SETUP SCREEN
  // ====================================================

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFFAF9FE),

      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),

            child: ConstrainedBox(
              constraints: const BoxConstraints(
                maxWidth: 480,
              ),

              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [

                  const Icon(
                    Icons.pets,
                    color: pvPurple,
                    size: 58,
                  ),

                  const SizedBox(height: 12),

                  const Text(
                    'Complete your PetVision profile',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 24,
                      fontWeight: FontWeight.w800,
                      color: pvInk,
                    ),
                  ),

                  const SizedBox(height: 8),

                  const Text(
                    'Choose your account type. Each role has its own dashboard and tools.',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: Colors.black54,
                    ),
                  ),

                  const SizedBox(height: 24),

                  // FULL NAME

                  TextField(
                    controller: _name,
                    decoration: _decoration(
                      'Full name',
                      Icons.person_outline,
                    ),
                  ),

                  const SizedBox(height: 14),

                  // ACCOUNT ROLE

                  DropdownButtonFormField<String>(
                    value: _role,

                    decoration: _decoration(
                      'Account role',
                      Icons.badge_outlined,
                    ),

                    items: const [
                      DropdownMenuItem(
                        value: 'pet_owner',
                        child: Text('Pet Owner'),
                      ),

                      DropdownMenuItem(
                        value: 'veterinarian',
                        child: Text('Veterinarian'),
                      ),

                      DropdownMenuItem(
                        value: 'service_provider',
                        child: Text('Pet Service Provider'),
                      ),
                    ],

                    onChanged: _saving
                        ? null
                        : (value) {
                      setState(() {
                        _role = value ?? 'pet_owner';
                      });
                    },
                  ),

                  // ======================================
                  // VETERINARIAN DETAILS
                  // ======================================

                  if (_role == 'veterinarian') ...[
                    const SizedBox(height: 14),

                    TextField(
                      controller: _qualification,
                      decoration: _decoration(
                        'Qualification / License details',
                        Icons.school_outlined,
                      ),
                    ),

                    const SizedBox(height: 14),

                    TextField(
                      controller: _experience,
                      keyboardType: TextInputType.number,
                      decoration: _decoration(
                        'Years of experience',
                        Icons.work_outline,
                      ),
                    ),

                    const SizedBox(height: 14),

                    TextField(
                      controller: _clinic,
                      decoration: _decoration(
                        'Clinic name',
                        Icons.local_hospital_outlined,
                      ),
                    ),

                    const SizedBox(height: 14),

                    TextField(
                      controller: _city,
                      decoration: _decoration(
                        'City / Area',
                        Icons.location_city_outlined,
                      ),
                    ),

                    const SizedBox(height: 10),

                    OutlinedButton.icon(
                      onPressed: _locating
                          ? null
                          : _captureLocation,

                      icon: Icon(
                        _lat == null
                            ? Icons.my_location
                            : Icons.check_circle,
                        color: pvPurple,
                      ),

                      label: Text(
                        _locating
                            ? 'Getting location...'
                            : _lat == null
                            ? 'Use my current clinic location'
                            : 'Clinic location captured',
                      ),
                    ),

                    if (_lat != null && _lng != null)
                      const Padding(
                        padding: EdgeInsets.only(top: 6),
                        child: Text(
                          'Clinic coordinates saved.',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            color: Colors.black54,
                            fontSize: 12,
                          ),
                        ),
                      ),
                  ],

                  // ======================================
                  // SERVICE PROVIDER DETAILS
                  // ======================================

                  if (_role == 'service_provider') ...[
                    const SizedBox(height: 14),

                    TextField(
                      controller: _business,
                      decoration: _decoration(
                        'Business name',
                        Icons.business_outlined,
                      ),
                    ),
                  ],

                  const SizedBox(height: 22),

                  // SAVE BUTTON

                  SizedBox(
                    height: 52,

                    child: ElevatedButton(
                      onPressed: _saving ? null : _save,

                      child: _saving
                          ? const SizedBox(
                        height: 22,
                        width: 22,
                        child: CircularProgressIndicator(
                          color: Colors.white,
                          strokeWidth: 2,
                        ),
                      )
                          : const Text(
                        'Save and continue',
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ),

                  const SizedBox(height: 12),

                  // SIGN OUT BUTTON

                  TextButton.icon(
                    onPressed: _saving ? null : _signOut,
                    icon: const Icon(Icons.logout),
                    label: const Text('Sign out'),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

// ======================================================
// ROLE GATE - FIRESTORE ROLE CHECKING & DASHBOARD ROUTING
// ======================================================


class RoleGate extends StatefulWidget {
  final User user;

  const RoleGate({
    super.key,
    required this.user,
  });

  @override
  State<RoleGate> createState() => _RoleGateState();
}

class _RoleGateState extends State<RoleGate> {
  late Stream<DocumentSnapshot<Map<String, dynamic>>> _profileStream;

  bool _selectionCompleted = false;

  @override
  void initState() {
    super.initState();
    _loadProfileStream();
  }

  void _loadProfileStream() {
    _profileStream = context
        .read<RoleProvider>()
        .watchProfile(widget.user.uid);
  }

  void _onSelectionCompleted() {
    if (!mounted) return;

    setState(() {
      _selectionCompleted = true;
    });
  }

  void _retry() {
    setState(() {
      _loadProfileStream();
    });
  }

  Widget _loadingScreen() {
    return const Scaffold(
      body: Center(
        child: CircularProgressIndicator(
          color: pvPurple,
        ),
      ),
    );
  }

  Widget _errorScreen(Object error) {
    return Scaffold(
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(
                Icons.error_outline,
                color: Colors.red,
                size: 48,
              ),
              const SizedBox(height: 14),
              const Text(
                'Unable to load your profile.',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                error.toString(),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 18),
              ElevatedButton.icon(
                onPressed: _retry,
                icon: const Icon(Icons.refresh),
                label: const Text('Retry'),
              ),
            ],
          ),
        ),
      ),
    );
  }


  @override
  Widget build(BuildContext context) {
    return StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
      stream: _profileStream,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return _loadingScreen();
        }

        if (snapshot.hasError) {
          return _errorScreen(snapshot.error!);
        }

        final document = snapshot.data;

// Profile does not exist yet.
        if (document == null || !document.exists) {
          return RoleSetupScreen(
            user: widget.user,
            existingProfile: const {},
            onCompleted: _onSelectionCompleted,
          );
        }

        final profile = document.data() ?? {};

        final role = (profile['role'] ?? '')
            .toString()
            .trim()
            .toLowerCase();

// 1. Admin Dashboard
        if (role == 'admin') {
          return AdminDashboard(user: widget.user);
        }

// 2. Pet Owner Dashboard
        if (role == 'pet_owner') {
          return PetVisionShell(user: widget.user);
        }

// 3. Veterinarian Dashboard
        if (role == 'veterinarian') {
          return VeterinarianDashboard(
            user: widget.user,
            profile: profile,
          );
        }

// 4. Service Provider Dashboard
        if (role == 'service_provider') {
          return ServiceProviderDashboard(
            user: widget.user,
            profile: profile,
          );
        }

// 5. Unknown or missing role
        return RoleSetupScreen(
          user: widget.user,
          existingProfile: profile,
          onCompleted: _onSelectionCompleted,
        );
      },
    );
  }
}