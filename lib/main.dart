import 'dart:async';
import 'package:pet_vision/screens/health/health_tracking_module.dart';
import 'package:pet_vision/providers/pet_profile.dart';
import 'package:pet_vision/providers/remainder_provider.dart';
import 'package:pet_vision/screens/roles/role_screen.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:pet_vision/screens/pet/pet_profile_screen.dart';
import 'package:pet_vision/providers/auth_provider.dart' as pv_auth;
//import 'package:pet_vision/providers/pet_provider.dart';
import 'package:pet_vision/screens/remainders/reminders_screen.dart';
import 'package:pet_vision/providers/ai_analysis_provider.dart';
import 'package:pet_vision/providers/navigation_provider.dart';
import 'package:pet_vision/providers/role_provider.dart';
import 'package:pet_vision/screens/roles/role_screen.dart';
import 'package:pet_vision/screens/auth/login_screen.dart';
import 'package:pet_vision/screens/auth/splash_screen.dart';
import 'package:pet_vision/screens/pet/add_pet_screen.dart';
import 'package:pet_vision/screens/care/care_tips_screen.dart';
import 'package:pet_vision/screens/profile/profile_screens.dart';
import 'package:pet_vision/screens/pet_owner/pet_owner_marketplace_screen.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_app_check/firebase_app_check.dart';

import 'package:pet_vision/firebase_options.dart';
import 'package:pet_vision/cloudinary_service.dart';
import 'package:pet_vision/theme/petvision_theme.dart';

import 'package:pet_vision/screens/disease_analysis_screen.dart';
import 'package:pet_vision/screens/food_recommendation_screen.dart';
import 'package:pet_vision/screens/ai_analysis/media_upload_screen.dart';
import 'package:pet_vision/screens/ai_analysis/behavior_pet_selection_screen.dart';
import 'package:pet_vision/screens/ai_analysis/behavioral_history_screen.dart';
import 'package:pet_vision/screens/notifications/notifications_screen.dart';
import 'package:pet_vision/screens/pet/pet_profile_screen.dart';
import 'package:pet_vision/screens/health/health_records_screen.dart';
import 'package:pet_vision/screens/vet_finder/find_vet_screen.dart';
import 'package:pet_vision/screens/vaccination/vaccination_screens.dart';
import 'package:pet_vision/screens/consultation/consultation_home_widgets_screen.dart';
//import 'package:pet_vision/screens/reminders/reminders_screen.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  try {
    await Firebase.initializeApp(
      options: DefaultFirebaseOptions.currentPlatform,
    );

    if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android) {
      try {
        await FirebaseAppCheck.instance.activate(
          providerAndroid: kDebugMode
              ? const AndroidDebugProvider()
              : const AndroidPlayIntegrityProvider(),
        );
        if (kDebugMode) {
          await FirebaseAppCheck.instance.getToken(true);
        }
      } catch (e, st) {
        debugPrint('PetVision App Check Error: $e');
        debugPrintStack(stackTrace: st);
      }
    }
    runApp(const PetVisionApp());
  } catch (e, st) {
    debugPrint('Firebase Initialization Error: $e');
    debugPrintStack(stackTrace: st);
    runApp(MaterialApp(
      home: Scaffold(
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: SelectableText('App Initialization Error:\n$e'),
          ),
        ),
      ),
    ));
  }
}

class PetVisionApp extends StatelessWidget {
  const PetVisionApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
        providers: [
          ChangeNotifierProvider(create: (_) => pv_auth.AuthProvider()),
          ChangeNotifierProvider(create: (_) => PetProvider()),
          ChangeNotifierProvider(create: (_) => AIAnalysisProvider()),
          ChangeNotifierProvider(create: (_) => ReminderProvider()),
          ChangeNotifierProvider(create: (_) => NavigationProvider()),
          ChangeNotifierProvider(create: (_) => RoleProvider()),
        ],
        child: MaterialApp(
          title: 'PetVision',
          debugShowCheckedModeBanner: false,
          theme: ThemeData(
            useMaterial3: true,
            scaffoldBackgroundColor: const Color(0xFFFAF9FE),
            colorScheme: ColorScheme.fromSeed(seedColor: pvPurple),
            appBarTheme: const AppBarTheme(
              backgroundColor: Color(0xFFFAF9FE),
              foregroundColor: pvInk,
              elevation: 0,
              centerTitle: false,
            ),
            inputDecorationTheme: InputDecorationTheme(
              filled: true,
              fillColor: Colors.white,
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
                borderSide: const BorderSide(color: Color(0xFFE8E3F2)),
              ),
            ),
            elevatedButtonTheme: ElevatedButtonThemeData(
              style: ElevatedButton.styleFrom(
                backgroundColor: pvPurple,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 18),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
              ),
            ),
          ),
          home: const AuthGate(),
        ));
  }
}
class AuthGate extends StatelessWidget {
  const AuthGate({super.key});

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<User?>(
      stream: FirebaseAuth.instance.authStateChanges(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const SplashScreen();
        }

        if (snapshot.data != null) {
          return RoleGate(user: snapshot.data!);
        }

        return const LoginScreen();
      },
    );
  }
}

class _LoadingPage extends StatelessWidget {
  const _LoadingPage();
  @override
  Widget build(BuildContext context) => const Scaffold(
    body: Center(child: CircularProgressIndicator(color: pvPurple)),
  );
}

class _ErrorPage extends StatelessWidget {
  final String message;
  const _ErrorPage({required this.message});
  @override
  Widget build(BuildContext context) => Scaffold(
    body: Center(child: Padding(padding: const EdgeInsets.all(24), child: Text(message))),
  );
}

class PetVisionShell extends StatefulWidget {
  final User user;
  const PetVisionShell({super.key, required this.user});
  @override
  State<PetVisionShell> createState() => _PetVisionShellState();
}

class _PetVisionShellState extends State<PetVisionShell> {
  @override
  Widget build(BuildContext context) {
    final index = context.watch<NavigationProvider>().selectedIndex;
    final pages = [
      _DashboardPage(
        user: widget.user,
        onPets: () => context.read<NavigationProvider>().select(1),
        onBell: () => context.read<NavigationProvider>().select(3),
      ),
      _MyPetsPage(user: widget.user),
      const FindVetScreen(),
      const NotificationsScreen(),
      _ProfilePage(user: widget.user),
    ];
    return Scaffold(
      body: SafeArea(child: IndexedStack(index: index, children: pages)),
      bottomNavigationBar: NavigationBar(
        selectedIndex: index,
        onDestinationSelected: (v) => context.read<NavigationProvider>().select(v),
        backgroundColor: Colors.white,
        indicatorColor: pvLavender,
        destinations: const [
          NavigationDestination(icon: Icon(Icons.home_outlined), selectedIcon: Icon(Icons.home), label: 'Home'),
          NavigationDestination(icon: Icon(Icons.pets_outlined), selectedIcon: Icon(Icons.pets), label: 'My Pets'),
          NavigationDestination(
            icon: Icon(Icons.local_hospital_outlined),
            selectedIcon: Icon(Icons.local_hospital),
            label: 'Vet Services',
          ),
          NavigationDestination(icon: Icon(Icons.notifications_none), selectedIcon: Icon(Icons.notifications), label: 'Notifications'),
          NavigationDestination(icon: Icon(Icons.person_outline), selectedIcon: Icon(Icons.person), label: 'Profile'),
        ],
      ),
    );
  }
}

class _DashboardPage extends StatelessWidget {
  final User user;
  final VoidCallback onPets;
  final VoidCallback onBell;

  const _DashboardPage({
    required this.user,
    required this.onPets,
    required this.onBell,
  });

  void _openDiseaseAnalysis(BuildContext context) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => const DiseaseAnalysisScreen(),
      ),
    );
  }

  void _openBehaviorAnalysis(BuildContext context) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => const BehaviorPetSelectionScreen(),
      ),
    );
  }

  void _openFoodRecommendation(BuildContext context) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => const FoodRecommendationScreen(),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final first = user.displayName?.trim().isNotEmpty == true
        ? user.displayName!.trim().split(' ').first
        : (user.email?.split('@').first ?? 'Pet Parent');

    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 18, 20, 28),
      children: [
        // Header
        Row(
          children: [
            IconButton(
              tooltip: 'Menu',
              onPressed: () => Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => const PetVisionMenuScreen(),
                ),
              ),
              icon: const Icon(
                Icons.menu_rounded,
                color: pvPurple,
              ),
            ),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'PETVISION',
                    style: TextStyle(
                      letterSpacing: 2,
                      color: pvPurple,
                      fontWeight: FontWeight.w900,
                      fontSize: 12,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'Hello, $first!',
                    style: const TextStyle(
                      fontSize: 27,
                      fontWeight: FontWeight.w800,
                      color: pvInk,
                    ),
                  ),
                  const Text(
                    'Let’s care for your best friend.',
                    style: TextStyle(color: Colors.black54),
                  ),
                ],
              ),
            ),
            CircleAvatar(
              radius: 25,
              backgroundColor: pvLavender,
              child: IconButton(
                tooltip: 'Reminders',
                onPressed: onBell,
                icon: const Icon(
                  Icons.notifications_none,
                  color: pvPurple,
                ),
              ),
            ),
          ],
        ),

        const SizedBox(height: 22),

        // Welcome Banner
        Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: [
                Color(0xFF8769DA),
                Color(0xFF5E43AE),
              ],
            ),
            borderRadius: BorderRadius.circular(24),
          ),
          child: Row(
            children: [
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Healthy Pets\nHappy Life ♥',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 21,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    SizedBox(height: 6),
                    Text(
                      'Care, records and AI analysis in one place.',
                      style: TextStyle(color: Colors.white70),
                    ),
                  ],
                ),
              ),
              const Icon(
                Icons.pets,
                size: 65,
                color: Colors.white70,
              ),
            ],
          ),
        ),

        const SizedBox(height: 20),

        const Text(
          'Quick Access',
          style: TextStyle(
            fontSize: 19,
            fontWeight: FontWeight.bold,
            color: pvInk,
          ),
        ),

        const SizedBox(height: 12),

        // Quick Access
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            _AccessItem(
              icon: Icons.add_circle_outline,
              label: 'Add Pet',
              onTap: () => Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => AddPetScreen(user: user),
                ),
              ),
            ),
            _AccessItem(
              icon: Icons.pets,
              label: 'My Pets',
              onTap: onPets,
            ),
            _AccessItem(
              icon: Icons.favorite_border,
              label: 'Health',
              onTap: () => Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => HealthTrackingScreen(
                    ownerId: user.uid,
                  ),
                ),
              ),
            ),
            _AccessItem(
              icon: Icons.lightbulb_outline,
              label: 'Care Tips',
              onTap: () => Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => const CareTipsScreen(),
                ),
              ),
            ),
          ],
        ),

        const SizedBox(height: 20),

        const OnlineConsultationCard(),

        const SizedBox(height: 22),

        const YourAppointmentsSection(),

        const SizedBox(height: 20),

        // Quick Actions
        const Text(
          'Quick Actions',
          style: TextStyle(
            fontSize: 19,
            fontWeight: FontWeight.bold,
            color: pvInk,
          ),
        ),

        const SizedBox(height: 12),

        GridView.count(
          crossAxisCount: 2,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          crossAxisSpacing: 12,
          mainAxisSpacing: 12,
          childAspectRatio: 1.35,
          children: [
            _QuickCard(
              icon: Icons.pets,
              title: 'My Pets',
              sub: 'Manage pet profiles',
              onTap: onPets,
            ),
            _QuickCard(
              icon: Icons.health_and_safety,
              title: 'Disease Analysis',
              sub: 'AI skin health check',
              onTap: () => _openDiseaseAnalysis(context),
            ),
            _QuickCard(
              icon: Icons.auto_awesome,
              title: 'Behaviour Analysis',
              sub: 'AI behaviour insights',
              onTap: () => _openBehaviorAnalysis(context),
            ),
            _QuickCard(
              icon: Icons.restaurant_menu,
              title: 'Food Recommendation',
              sub: 'AI personalized diet plan',
              onTap: () => _openFoodRecommendation(context),
            ),
            _QuickCard(
              icon: Icons.calendar_month_outlined,
              title: 'Find a Veterinarian',
              sub: 'Verified doctors and appointments',
              onTap: () => Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => const FindVetScreen(),
                ),
              ),
            ),
            _QuickCard(
              icon: Icons.content_cut,
              title: 'Grooming & Boarding',
              sub: 'Browse and request pet services',
              onTap: () => Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => const PetOwnerMarketplaceScreen(
                    initialIndex: 1,
                  ),
                ),
              ),
            ),
            _QuickCard(
              icon: Icons.medical_services_outlined,
              title: 'Health Records',
              sub: 'View medical records',
              onTap: () => Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => HealthRecordsScreen(
                    ownerId: user.uid,
                  ),
                ),
              ),
            ),
          ],
        ),

        const SizedBox(height: 12),

        const SendMessageTile(),

        const SizedBox(height: 26),

        // My Pets
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Text(
              'My Pets',
              style: TextStyle(
                fontSize: 19,
                fontWeight: FontWeight.bold,
                color: pvInk,
              ),
            ),
            TextButton(
              onPressed: onPets,
              child: const Text('View All'),
            ),
          ],
        ),

        const SizedBox(height: 8),

        _PetList(
          ownerId: user.uid,
          compact: true,
        ),
      ],
    );
  }
}

class _AccessItem extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onTap;
  const _AccessItem({required this.icon, required this.label, required this.onTap});
  @override
  Widget build(BuildContext context) => InkWell(
    onTap: onTap,
    borderRadius: BorderRadius.circular(16),
    child: SizedBox(
      width: 76,
      child: Column(children: [
        Container(
          width: 58, height: 58,
          decoration: BoxDecoration(color: pvLavender, borderRadius: BorderRadius.circular(18)),
          child: Icon(icon, color: pvPurple, size: 28),
        ),
        const SizedBox(height: 6),
        Text(label, textAlign: TextAlign.center, maxLines: 1, overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: pvInk)),
      ]),
    ),
  );
}

class _QuickCard extends StatelessWidget {
  final IconData icon;
  final String title;
  final String sub;
  final VoidCallback onTap;
  const _QuickCard({required this.icon, required this.title, required this.sub, required this.onTap});
  @override
  Widget build(BuildContext context) => InkWell(
    onTap: onTap,
    borderRadius: BorderRadius.circular(18),
    child: Container(
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(18), border: Border.all(color: const Color(0xFFECE8F4))),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Icon(icon, color: pvPurple, size: 26),
        const SizedBox(height: 10),
        Text(title, style: const TextStyle(fontWeight: FontWeight.bold)),
        Text(sub, style: const TextStyle(color: Colors.black54, fontSize: 11)),
      ]),
    ),
  );
}

class _MyPetsPage extends StatelessWidget {
  final User user;
  const _MyPetsPage({required this.user});

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(20, 20, 20, 8),
    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      const Text('My Pets', style: TextStyle(fontSize: 27, fontWeight: FontWeight.w800, color: pvInk)),
      const SizedBox(height: 5),
      const Text('Your lovely companions.', style: TextStyle(color: Colors.black54)),
      const SizedBox(height: 14),
      SizedBox(width: double.infinity, child: ElevatedButton.icon(
        onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => AddPetScreen(user: user))),
        icon: const Icon(Icons.add), label: const Text('Add New Pet'),
      )),
      const SizedBox(height: 12),
      Expanded(child: _PetList(ownerId: user.uid)),
    ]),
  );
}

class _PetList extends StatelessWidget {
  final String ownerId;
  final bool compact;
  const _PetList({required this.ownerId, this.compact = false});

  void openAnalysis(BuildContext context, String id, String name, String species) {
    Navigator.push(context, MaterialPageRoute(builder: (_) => MediaUploadScreen(petId: id, petName: name, species: species)));
  }

  void openHistory(BuildContext context, String id) {
    Navigator.push(context, MaterialPageRoute(builder: (_) => BehavioralHistoryScreen(petId: id)));
  }

  @override
  Widget build(BuildContext context) => StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
    stream: context.read<PetProvider>().watchPets(ownerId),
    builder: (context, snapshot) {
      if (snapshot.hasError) return Center(child: Text('Could not load pets: ${snapshot.error}'));
      if (snapshot.connectionState == ConnectionState.waiting) return const Center(child: CircularProgressIndicator(color: pvPurple));
      final docs = snapshot.data?.docs ?? [];
      if (docs.isEmpty) return const _EmptyPets();
      return ListView.separated(
        shrinkWrap: compact,
        physics: compact ? const NeverScrollableScrollPhysics() : null,
        itemCount: docs.length,
        separatorBuilder: (_, __) => const SizedBox(height: 10),
        itemBuilder: (context, i) {
          final doc = docs[i];
          final data = doc.data();
          final name = data['name'] as String? ?? 'My Pet';
          final species = data['type'] as String? ?? 'Pet';
          final imageUrl = data['imageUrl'] as String? ?? '';
          return Card(
            color: Colors.white,
            elevation: 0,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18), side: const BorderSide(color: Color(0xFFECE8F4))),
            child: ListTile(
              contentPadding: const EdgeInsets.all(10),
              leading: ClipRRect(
                borderRadius: BorderRadius.circular(13),
                child: imageUrl.isNotEmpty
                    ? Image.network(imageUrl, width: 58, height: 58, fit: BoxFit.cover, errorBuilder: (_, __, ___) => const _PetIcon())
                    : const _PetIcon(),
              ),
              title: Text(name, style: const TextStyle(fontWeight: FontWeight.bold)),
              subtitle: Text(species),
              onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => PetProfileScreen(
                petId: doc.id, petName: name, species: species, imageUrl: imageUrl,
              ))),
              trailing: PopupMenuButton<String>(
                onSelected: (v) {
                  if (v == 'ai') openAnalysis(context, doc.id, name, species);
                  if (v == 'history') openHistory(context, doc.id);
                },
                itemBuilder: (_) => const [
                  PopupMenuItem(value: 'ai', child: Text('AI Analysis')),
                  PopupMenuItem(value: 'history', child: Text('Behaviour History')),
                ],
              ),
            ),
          );
        },
      );
    },
  );
}

class _PetIcon extends StatelessWidget {
  const _PetIcon();
  @override
  Widget build(BuildContext context) => Container(
    width: 58, height: 58, color: pvLavender,
    child: const Icon(Icons.pets, color: pvPurple, size: 30),
  );
}

class _EmptyPets extends StatelessWidget {
  const _EmptyPets();
  @override
  Widget build(BuildContext context) => const Center(
    child: Padding(
      padding: EdgeInsets.all(24),
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        CircleAvatar(radius: 38, backgroundColor: pvLavender, child: Icon(Icons.pets, color: pvPurple, size: 38)),
        SizedBox(height: 12),
        Text('No pets added yet', style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold)),
        SizedBox(height: 5),
        Text('Add your first pet to get started.', style: TextStyle(color: Colors.black54)),
      ]),
    ),
  );
}

class _ProfilePage extends StatelessWidget {
  final User user;
  const _ProfilePage({required this.user});

  @override
  Widget build(BuildContext context) => ListView(padding: const EdgeInsets.all(20), children: [
    const SizedBox(height: 18),
    const CircleAvatar(radius: 43, backgroundColor: pvLavender, child: Icon(Icons.person, color: pvPurple, size: 45)),
    const SizedBox(height: 14),
    Text(user.displayName?.isNotEmpty == true ? user.displayName! : 'Pet Parent',
        textAlign: TextAlign.center, style: const TextStyle(fontSize: 23, fontWeight: FontWeight.bold)),
    const SizedBox(height: 5),
    Text(user.email ?? '', textAlign: TextAlign.center, style: const TextStyle(color: Colors.black54)),
    const SizedBox(height: 26),
    _ProfileTile(icon: Icons.person_outline, title: 'Account information',
        onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const AccountInfoScreen()))),
    _ProfileTile(icon: Icons.security_outlined, title: 'Privacy & security',
        onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const PrivacySecurityScreen()))),
    _ProfileTile(icon: Icons.help_outline, title: 'Help & support',
        onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const HelpSupportScreen()))),
    const SizedBox(height: 16),
    OutlinedButton.icon(
      onPressed: () => context.read<pv_auth.AuthProvider>().signOut(),
      icon: const Icon(Icons.logout),
      label: const Text('Log Out'),
      style: OutlinedButton.styleFrom(foregroundColor: Colors.redAccent, padding: const EdgeInsets.all(14)),
    ),
  ]);
}

class _ProfileTile extends StatelessWidget {
  final IconData icon;
  final String title;
  final VoidCallback onTap;
  const _ProfileTile({required this.icon, required this.title, required this.onTap});
  @override
  Widget build(BuildContext context) => Card(
    color: Colors.white, elevation: 0,
    child: ListTile(leading: Icon(icon, color: pvPurple), title: Text(title), trailing: const Icon(Icons.chevron_right), onTap: onTap),
  );
}