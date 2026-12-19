import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:pet_vision/providers/role_provider.dart';
import 'package:pet_vision/theme/petvision_theme.dart';
import 'package:pet_vision/screens/shared/role_widgets.dart';
import 'package:pet_vision/screens/vaterinarian/vaterinarian_dashboard.dart';
import 'package:pet_vision/screens/service_provider/service_provider_dashboard.dart';
import 'package:pet_vision/screens/admin/admin_dashboard.dart';
import 'package:pet_vision/providers/auth_provider.dart' as pv_auth;
import 'package:pet_vision/main.dart' show PetVisionShell;
import 'package:pet_vision/services/location_service.dart';

class RoleGate extends StatelessWidget {
  final User user;
  const RoleGate({super.key, required this.user});

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
      stream: context.read<RoleProvider>().watchProfile(user.uid),
      builder: (context, snap) {
        if (snap.connectionState == ConnectionState.waiting) {
          return const Scaffold(body: Center(child: CircularProgressIndicator()));
        }
        if (snap.hasError) return MessagePage(title: 'Profile error', message: snap.error.toString());
        final data = snap.data?.data();
        final role = data?['role']?.toString();
        if (role == null || !roleNames.containsKey(role)) {
          return RoleSetupScreen(user: user);
        }
        if (role == 'pet_owner') return PetVisionShell(user: user);
        if (role == 'veterinarian') return VeterinarianDashboard(user: user, profile: data!);
        if (role == 'service_provider') return ServiceProviderDashboard(user: user, profile: data!);
        if (role == 'admin') return AdminDashboard(user: user);
        return RoleSetupScreen(user: user);
      },
    );
  }
}

class RoleSetupScreen extends StatefulWidget {
  final User user;
  const RoleSetupScreen({super.key, required this.user});
  @override
  State<RoleSetupScreen> createState() => _RoleSetupScreenState();
}

class _RoleSetupScreenState extends State<RoleSetupScreen> {
  final _name = TextEditingController();
  final _qualification = TextEditingController();
  final _experience = TextEditingController();
  final _business = TextEditingController();
  final _clinic = TextEditingController();
  final _city = TextEditingController();
  double? _lat, _lng;
  bool _locating = false;
  String _role = 'pet_owner';
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _name.text = widget.user.displayName ?? '';
  }

  @override
  void dispose() {
    _name.dispose(); _qualification.dispose(); _experience.dispose(); _business.dispose(); _clinic.dispose(); _city.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_name.text.trim().isEmpty) {
      _show('Please enter your full name.'); return;
    }
    if (_role == 'veterinarian' && (_qualification.text.trim().isEmpty || _experience.text.trim().isEmpty)) {
      _show('Enter your qualification and experience.'); return;
    }
    if (_role == 'service_provider' && _business.text.trim().isEmpty) {
      _show('Enter your business name.'); return;
    }
    setState(() => _saving = true);
    try {
      await context.read<RoleProvider>().saveRoleProfile(
        uid: widget.user.uid,
        email: widget.user.email ?? '',
        fullName: _name.text,
        role: _role,
        extra: {
          if (_role == 'veterinarian') 'qualification': _qualification.text.trim(),
          if (_role == 'veterinarian') 'experience': _experience.text.trim(),
          if (_role == 'veterinarian') 'clinicName': _clinic.text.trim(),
          if (_role == 'veterinarian') 'city': _city.text.trim(),
          if (_role == 'veterinarian' && _lat != null) 'latitude': _lat,
          if (_role == 'veterinarian' && _lng != null) 'longitude': _lng,
          if (_role == 'service_provider') 'businessName': _business.text.trim(),
        },
      );
    } catch (e) { _show('Could not save profile: $e'); }
    finally { if (mounted) setState(() => _saving = false); }
  }

  Future<void> _captureLocation() async {
    setState(() => _locating = true);
    try {
      final r = await LocationService.current();
      setState(() { _lat = r.lat; _lng = r.lng; });
      if (_city.text.trim().isEmpty && r.label != 'Current location') _city.text = r.label;
      _show('Clinic location saved.');
    } on LocationException catch (e) {
      _show(e.message);
    } catch (e) {
      _show('Could not get location: $e');
    } finally {
      if (mounted) setState(() => _locating = false);
    }
  }

  void _show(String s) => ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(s)));

  @override
  Widget build(BuildContext context) => Scaffold(
    body: SafeArea(child: Center(child: SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: ConstrainedBox(constraints: const BoxConstraints(maxWidth: 480), child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Icon(Icons.pets, color: pvPurple, size: 58),
          const SizedBox(height: 12),
          const Text('Complete your PetVision profile', textAlign: TextAlign.center,
              style: TextStyle(fontSize: 24, fontWeight: FontWeight.w800, color: pvInk)),
          const SizedBox(height: 8),
          const Text('Choose one account type. Each role has its own dashboard and tools.',
              textAlign: TextAlign.center, style: TextStyle(color: Colors.black54)),
          const SizedBox(height: 24),
          TextField(controller: _name, decoration: const InputDecoration(labelText: 'Full name', prefixIcon: Icon(Icons.person_outline))),
          const SizedBox(height: 14),
          DropdownButtonFormField<String>(
            value: _role,
            decoration: const InputDecoration(labelText: 'Account role', prefixIcon: Icon(Icons.badge_outlined)),
            items: const [
              DropdownMenuItem(value: 'pet_owner', child: Text('Pet Owner')),
              DropdownMenuItem(value: 'veterinarian', child: Text('Veterinarian')),
              DropdownMenuItem(value: 'service_provider', child: Text('Pet Service Provider')),
            ],
            onChanged: (v) => setState(() => _role = v ?? 'pet_owner'),
          ),
          if (_role == 'veterinarian') ...[
            const SizedBox(height: 14),
            TextField(controller: _qualification, decoration: const InputDecoration(labelText: 'Qualification / License details')),
            const SizedBox(height: 14),
            TextField(controller: _experience, decoration: const InputDecoration(labelText: 'Years of experience')),
            const SizedBox(height: 14),
            TextField(controller: _clinic, decoration: const InputDecoration(labelText: 'Clinic name', prefixIcon: Icon(Icons.local_hospital_outlined))),
            const SizedBox(height: 14),
            TextField(controller: _city, decoration: const InputDecoration(labelText: 'City / Area', prefixIcon: Icon(Icons.location_city_outlined))),
            const SizedBox(height: 10),
            OutlinedButton.icon(
              onPressed: _locating ? null : _captureLocation,
              icon: Icon(_lat == null ? Icons.my_location : Icons.check_circle, color: pvPurple),
              label: Text(_lat == null ? 'Use my current location as clinic location' : 'Clinic location captured'),
            ),
          ],
          if (_role == 'service_provider') ...[
            const SizedBox(height: 14),
            TextField(controller: _business, decoration: const InputDecoration(labelText: 'Business name')),
          ],
          const SizedBox(height: 22),
          ElevatedButton(
            onPressed: _saving ? null : _save,
            child: _saving ? const CircularProgressIndicator(color: Colors.white) : const Text('Save and continue'),
          ),
          const SizedBox(height: 12),
          TextButton(onPressed: () => context.read<pv_auth.AuthProvider>().signOut(), child: const Text('Sign out')),
        ],
      )),
    ))),
  );
}
