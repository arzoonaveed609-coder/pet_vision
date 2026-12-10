import 'dart:typed_data';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_app_check/firebase_app_check.dart';
import 'package:image_picker/image_picker.dart';
import 'package:flutter_image_compress/flutter_image_compress.dart';

import 'package:pet_vision/firebase_options.dart';
import 'package:pet_vision/cloudinary_service.dart';
import 'package:pet_vision/theme/petvision_theme.dart';

import 'package:pet_vision/screens/disease_analysis_screen.dart';
import 'package:pet_vision/screens/food_recommendation_screen.dart';
import 'package:pet_vision/screens/ai_analysis/media_upload_screen.dart';
import 'package:pet_vision/screens/ai_analysis/behavioral_history_screen.dart';
import 'package:pet_vision/screens/pet/pet_profile_screen.dart';
import 'package:pet_vision/screens/health/health_records_screen.dart';
import 'package:pet_vision/screens/reminders/reminders_screen.dart';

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
    return MaterialApp(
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
    );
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
          return const _LoadingPage();
        }
        if (snapshot.hasError) {
          return _ErrorPage(message: 'Authentication Error: ${snapshot.error}');
        }
        if (snapshot.data != null) return PetVisionShell(user: snapshot.data!);
        return const AuthScreen();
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

class AuthScreen extends StatefulWidget {
  const AuthScreen({super.key});
  @override
  State<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends State<AuthScreen> {
  final email = TextEditingController();
  final password = TextEditingController();
  bool loginMode = true;
  bool busy = false;
  bool hidePassword = true;

  Future<void> submit() async {
    final e = email.text.trim();
    final p = password.text;
    if (e.isEmpty || p.isEmpty) {
      message('Please enter email and password.');
      return;
    }
    setState(() => busy = true);
    try {
      if (loginMode) {
        await FirebaseAuth.instance.signInWithEmailAndPassword(email: e, password: p);
      } else {
        await FirebaseAuth.instance.createUserWithEmailAndPassword(email: e, password: p);
      }
    } on FirebaseAuthException catch (ex) {
      final text = switch (ex.code) {
        'email-already-in-use' => 'Email already registered.',
        'invalid-email' => 'Invalid email address.',
        'weak-password' => 'Password must be at least 6 characters.',
        'user-not-found' || 'wrong-password' || 'invalid-credential' => 'Incorrect email or password.',
        'operation-not-allowed' => 'Enable Email/Password in Firebase Console.',
        _ => ex.message ?? 'Authentication failed.',
      };
      message(text);
    } catch (ex) {
      message('Error: $ex');
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  void message(String text) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));
  }

  @override
  void dispose() {
    email.dispose();
    password.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            colors: [Color(0xFFF4F0FF), Color(0xFFFCFBFF)],
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
          ),
        ),
        child: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(24),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 440),
                child: Column(
                  children: [
                    Container(
                      height: 92, width: 92,
                      decoration: BoxDecoration(color: pvPurple, borderRadius: BorderRadius.circular(28)),
                      child: const Icon(Icons.pets, color: Colors.white, size: 52),
                    ),
                    const SizedBox(height: 18),
                    const Text('PETVISION', style: TextStyle(letterSpacing: 3, color: pvPurple, fontWeight: FontWeight.w900)),
                    const SizedBox(height: 8),
                    Text(loginMode ? 'Welcome Back!' : 'Create Account',
                        style: const TextStyle(fontSize: 29, fontWeight: FontWeight.w800, color: pvInk)),
                    const SizedBox(height: 8),
                    const Text('Smart care for your beloved companion',
                        textAlign: TextAlign.center, style: TextStyle(color: Colors.black54)),
                    const SizedBox(height: 30),
                    TextField(
                      controller: email,
                      keyboardType: TextInputType.emailAddress,
                      decoration: const InputDecoration(labelText: 'Email Address', prefixIcon: Icon(Icons.email_outlined)),
                    ),
                    const SizedBox(height: 14),
                    TextField(
                      controller: password,
                      obscureText: hidePassword,
                      decoration: InputDecoration(
                        labelText: 'Password',
                        prefixIcon: const Icon(Icons.lock_outline),
                        suffixIcon: IconButton(
                          onPressed: () => setState(() => hidePassword = !hidePassword),
                          icon: Icon(hidePassword ? Icons.visibility_outlined : Icons.visibility_off_outlined),
                        ),
                      ),
                    ),
                    const SizedBox(height: 20),
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton(
                        onPressed: busy ? null : submit,
                        child: busy
                            ? const SizedBox(height: 20, width: 20, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                            : Text(loginMode ? 'Login' : 'Create Account'),
                      ),
                    ),
                    TextButton(
                      onPressed: busy ? null : () => setState(() => loginMode = !loginMode),
                      child: Text(loginMode ? "Don't have an account? Sign Up" : 'Already have an account? Login'),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class PetVisionShell extends StatefulWidget {
  final User user;
  const PetVisionShell({super.key, required this.user});
  @override
  State<PetVisionShell> createState() => _PetVisionShellState();
}

class _PetVisionShellState extends State<PetVisionShell> {
  int index = 0;

  @override
  Widget build(BuildContext context) {
    final pages = [
      _DashboardPage(user: widget.user, onPets: () => setState(() => index = 1)),
      _MyPetsPage(user: widget.user),
      HealthRecordsScreen(ownerId: widget.user.uid),
      RemindersScreen(ownerId: widget.user.uid),
      _ProfilePage(user: widget.user),
    ];
    return Scaffold(
      body: SafeArea(child: IndexedStack(index: index, children: pages)),
      bottomNavigationBar: NavigationBar(
        selectedIndex: index,
        onDestinationSelected: (v) => setState(() => index = v),
        backgroundColor: Colors.white,
        indicatorColor: pvLavender,
        destinations: const [
          NavigationDestination(icon: Icon(Icons.home_outlined), selectedIcon: Icon(Icons.home), label: 'Home'),
          NavigationDestination(icon: Icon(Icons.pets_outlined), selectedIcon: Icon(Icons.pets), label: 'My Pets'),
          NavigationDestination(icon: Icon(Icons.favorite_border), selectedIcon: Icon(Icons.favorite), label: 'Health'),
          NavigationDestination(icon: Icon(Icons.notifications_none), selectedIcon: Icon(Icons.notifications), label: 'Reminders'),
          NavigationDestination(icon: Icon(Icons.person_outline), selectedIcon: Icon(Icons.person), label: 'Profile'),
        ],
      ),
    );
  }
}

class _DashboardPage extends StatelessWidget {
  final User user;
  final VoidCallback onPets;

  const _DashboardPage({
    required this.user,
    required this.onPets,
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
        builder: (_) => const MediaUploadScreen(
          petId: '',
          petName: '',
          species: '',
        ),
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
            const CircleAvatar(
              radius: 25,
              backgroundColor: pvLavender,
              child: Icon(Icons.pets, color: pvPurple),
            ),
          ],
        ),

        const SizedBox(height: 22),

        // Welcome banner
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
                      'Healthy pets, happier days.',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 21,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    SizedBox(height: 6),
                    Text(
                      'Manage care, records and AI analysis.',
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

        const SizedBox(height: 26),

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
              onTap: onPets,
            ),

            _QuickCard(
              icon: Icons.restaurant_menu,
              title: 'Food Recommendation',
              sub: 'AI personalized diet plan',
              onTap: () => _openFoodRecommendation(context),
            ),

            _QuickCard(
              icon: Icons.medical_services_outlined,
              title: 'Health Records',
              sub: 'View medical records',
              onTap: () {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text(
                      'Open Health tab to view records.',
                    ),
                  ),
                );
              },
            ),
          ],
        ),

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
    stream: FirebaseFirestore.instance.collection('pets').where('ownerId', isEqualTo: ownerId).snapshots(),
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

class AddPetScreen extends StatefulWidget {
  final User user;
  const AddPetScreen({super.key, required this.user});
  @override
  State<AddPetScreen> createState() => _AddPetScreenState();
}

class _AddPetScreenState extends State<AddPetScreen> {
  final name = TextEditingController();
  final type = TextEditingController();
  Uint8List? imageBytes;
  String? imageName;
  bool saving = false;
  bool compressing = false;

  Future<Uint8List> compress(Uint8List bytes) async {
    Uint8List result = bytes;
    for (final config in [
      {'width': 1600, 'quality': 75},
      {'width': 1280, 'quality': 65},
      {'width': 1024, 'quality': 50},
    ]) {
      result = await FlutterImageCompress.compressWithList(
        bytes,
        minWidth: config['width']!, minHeight: config['width']!,
        quality: config['quality']!, format: CompressFormat.jpeg, keepExif: false,
      );
      if (result.length <= 1024 * 1024) break;
    }
    if (result.isEmpty) throw Exception('Image compression failed.');
    return result;
  }

  Future<void> pick() async {
    try {
      final file = await ImagePicker().pickImage(source: ImageSource.gallery);
      if (file == null) return;
      setState(() => compressing = true);
      final bytes = await file.readAsBytes();
      final ready = kIsWeb ? bytes : await compress(bytes);
      if (!mounted) return;
      setState(() {
        imageBytes = ready;
        imageName = 'pet_${DateTime.now().millisecondsSinceEpoch}.jpg';
        compressing = false;
      });
    } catch (e) {
      if (mounted) {
        setState(() => compressing = false);
        message('Image selection error: $e');
      }
    }
  }

  Future<void> save() async {
    if (name.text.trim().isEmpty || type.text.trim().isEmpty || imageBytes == null) {
      message('Please enter pet name, type and select an image.');
      return;
    }
    setState(() => saving = true);
    try {
      final url = await CloudinaryService.uploadImage(imageBytes!, imageName!);
      await FirebaseFirestore.instance.collection('pets').add({
        'name': name.text.trim(),
        'type': type.text.trim(),
        'imageUrl': url,
        'ownerId': widget.user.uid,
        'createdAt': FieldValue.serverTimestamp(),
      });
      if (!mounted) return;
      message('Pet saved successfully!');
      Navigator.pop(context);
    } catch (e) {
      message('Pet save error: $e');
    } finally {
      if (mounted) setState(() => saving = false);
    }
  }

  void message(String text) {
    if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));
  }

  @override
  void dispose() {
    name.dispose();
    type.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Add Your Pet')),
    body: ListView(padding: const EdgeInsets.all(20), children: [
      Center(
        child: InkWell(
          onTap: saving || compressing ? null : pick,
          borderRadius: BorderRadius.circular(22),
          child: Container(
            height: 170, width: 170,
            decoration: BoxDecoration(color: pvLavender, borderRadius: BorderRadius.circular(22), border: Border.all(color: pvPurple.withOpacity(.25))),
            child: compressing
                ? const Center(child: CircularProgressIndicator(color: pvPurple))
                : imageBytes == null
                ? const Column(mainAxisAlignment: MainAxisAlignment.center, children: [
              Icon(Icons.add_a_photo_outlined, size: 42, color: pvPurple),
              SizedBox(height: 8), Text('Select Pet Image'),
            ])
                : ClipRRect(borderRadius: BorderRadius.circular(21), child: Image.memory(imageBytes!, fit: BoxFit.cover)),
          ),
        ),
      ),
      const SizedBox(height: 22),
      TextField(controller: name, decoration: const InputDecoration(labelText: 'Pet Name', prefixIcon: Icon(Icons.pets))),
      const SizedBox(height: 14),
      TextField(controller: type, decoration: const InputDecoration(labelText: 'Pet Type (Dog, Cat etc.)', prefixIcon: Icon(Icons.category_outlined))),
      const SizedBox(height: 22),
      ElevatedButton(
        onPressed: saving || compressing ? null : save,
        child: saving ? const SizedBox(height: 20, width: 20, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white)) : const Text('Upload Image & Save Pet'),
      ),
    ]),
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
    const _ProfileTile(icon: Icons.person_outline, title: 'Account information'),
    const _ProfileTile(icon: Icons.security_outlined, title: 'Privacy & security'),
    const _ProfileTile(icon: Icons.help_outline, title: 'Help & support'),
    const SizedBox(height: 16),
    OutlinedButton.icon(
      onPressed: () => FirebaseAuth.instance.signOut(),
      icon: const Icon(Icons.logout),
      label: const Text('Log Out'),
      style: OutlinedButton.styleFrom(foregroundColor: Colors.redAccent, padding: const EdgeInsets.all(14)),
    ),
  ]);
}

class _ProfileTile extends StatelessWidget {
  final IconData icon;
  final String title;
  const _ProfileTile({required this.icon, required this.title});
  @override
  Widget build(BuildContext context) => Card(
    color: Colors.white, elevation: 0,
    child: ListTile(leading: Icon(icon, color: pvPurple), title: Text(title), trailing: const Icon(Icons.chevron_right)),
  );
}