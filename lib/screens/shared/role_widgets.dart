import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:pet_vision/theme/petvision_theme.dart';
import 'package:pet_vision/providers/auth_provider.dart' as pv_auth;

const roleNames = {
  'pet_owner': 'Pet Owner',
  'veterinarian': 'Veterinarian',
  'service_provider': 'Pet Service Provider',
  'admin': 'Administrator',
};

class RoleScaffold extends StatelessWidget {
  final String title, subtitle;
  final IconData icon;
  final List<String> destinations;
  final List<Widget> children;
  const RoleScaffold({super.key, required this.title, required this.subtitle, required this.icon, required this.destinations, required this.children});
  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: Text(title, style: const TextStyle(fontWeight: FontWeight.w800)),
      actions: [IconButton(tooltip: 'Sign out', onPressed: () => context.read<pv_auth.AuthProvider>().signOut(), icon: const Icon(Icons.logout))],
    ),
    body: ListView(padding: const EdgeInsets.all(18), children: [
      Container(padding: const EdgeInsets.all(20), decoration: BoxDecoration(
          gradient: const LinearGradient(colors: [Color(0xFF8769DA), Color(0xFF5E43AE)]),
          borderRadius: BorderRadius.circular(22)),
          child: Row(children: [Icon(icon, color: Colors.white, size: 38), const SizedBox(width: 14),
            Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(subtitle, style: const TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold)),
              const Text('Smart Care. Healthy Paws.', style: TextStyle(color: Colors.white70)),
            ]))])),
      const SizedBox(height: 18), ...children,
    ]),
  );
}

class VerificationBanner extends StatelessWidget {
  final bool approved; final String role;
  const VerificationBanner({super.key, required this.approved, required this.role});
  @override
  Widget build(BuildContext context) => Card(child: ListTile(
    leading: Icon(approved ? Icons.verified : Icons.hourglass_top, color: approved ? Colors.green : Colors.orange),
    title: Text(approved ? '$role verified' : 'Verification pending'),
    subtitle: Text(approved ? 'You can now manage requests.' : 'Admin approval is required before accepting requests.'),
  ));
}

class SectionTitle extends StatelessWidget {
  final String title; const SectionTitle(this.title, {super.key});
  @override
  Widget build(BuildContext context) => Padding(padding: const EdgeInsets.fromLTRB(2, 18, 2, 8),
      child: Text(title, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: pvInk)));
}

class InfoCard extends StatelessWidget {
  final Map<String, dynamic> items; const InfoCard({super.key, required this.items});
  @override
  Widget build(BuildContext context) => Card(child: Padding(padding: const EdgeInsets.all(14), child: Column(
      children: items.entries.map((e) => Padding(padding: const EdgeInsets.symmetric(vertical: 5),
          child: Row(children: [Expanded(child: Text(e.key, style: const TextStyle(color: Colors.black54))),
            Flexible(child: Text('${e.value}', textAlign: TextAlign.end, style: const TextStyle(fontWeight: FontWeight.w600)))]))).toList())));
}

class MessagePage extends StatelessWidget {
  final String title, message; const MessagePage({super.key, required this.title, required this.message});
  @override
  Widget build(BuildContext context) => Scaffold(appBar: AppBar(title: Text(title)), body: Center(child: Padding(padding: const EdgeInsets.all(24), child: Text(message))));
}
