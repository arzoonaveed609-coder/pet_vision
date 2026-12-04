import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';

import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_app_check/firebase_app_check.dart';

import 'package:image_picker/image_picker.dart';
import 'package:flutter_image_compress/flutter_image_compress.dart';

import 'package:pet_vision/firebase_options.dart';
import 'package:pet_vision/cloudinary_service.dart';

import 'package:pet_vision/screens/ai_analysis/media_upload_screen.dart';
import 'package:pet_vision/screens/ai_analysis/behavioral_history_screen.dart';

// ================= MAIN =================


Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  try {
    debugPrint('PetVision: Initializing Firebase...');

    await Firebase.initializeApp(
      options: DefaultFirebaseOptions.currentPlatform,
    ).timeout(const Duration(seconds: 20));

    debugPrint('PetVision: Firebase initialized successfully');

    // App Check temporarily disabled for startup testing.
    // We will configure it again after confirming app startup.

    runApp(const MyApp());

  } catch (e, stackTrace) {
    debugPrint('PetVision Startup Error: $e');
    debugPrintStack(stackTrace: stackTrace);

    runApp(
      MaterialApp(
        debugShowCheckedModeBanner: false,
        home: Scaffold(
          body: Center(
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: SelectableText(
                'Startup Error:\n$e',
                textAlign: TextAlign.center,
              ),
            ),
          ),
        ),
      ),
    );
  }
}


// ================= APP =================

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'PetVision',
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(
          seedColor: Colors.teal,
        ),
        useMaterial3: true,
      ),
      home: const AuthGate(),
    );
  }
}

// ================= AUTH GATE =================

class AuthGate extends StatelessWidget {
  const AuthGate({super.key});

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<User?>(
      stream: FirebaseAuth.instance.authStateChanges(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Scaffold(
            body: Center(
              child: CircularProgressIndicator(),
            ),
          );
        }

        if (snapshot.hasError) {
          return Scaffold(
            body: Center(
              child: Text('Authentication Error: ${snapshot.error}'),
            ),
          );
        }

        if (snapshot.hasData) {
          return PetHomePage(user: snapshot.data!);
        }

        return const AuthScreen();
      },
    );
  }
}

// ================= LOGIN / SIGNUP =================

class AuthScreen extends StatefulWidget {
  const AuthScreen({super.key});

  @override
  State<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends State<AuthScreen> {
  final emailController = TextEditingController();
  final passwordController = TextEditingController();

  bool isLogin = true;
  bool isLoading = false;

  Future<void> authenticate() async {
    final email = emailController.text.trim();
    final password = passwordController.text.trim();

    if (email.isEmpty || password.isEmpty) {
      showMessage('Please enter email and password.');
      return;
    }

    setState(() => isLoading = true);

    try {
      if (isLogin) {
        await FirebaseAuth.instance.signInWithEmailAndPassword(
          email: email,
          password: password,
        );
      } else {
        await FirebaseAuth.instance.createUserWithEmailAndPassword(
          email: email,
          password: password,
        );
      }
    } on FirebaseAuthException catch (e) {
      String message;

      switch (e.code) {
        case 'email-already-in-use':
          message = 'Email already registered.';
          break;
        case 'invalid-email':
          message = 'Invalid email address.';
          break;
        case 'weak-password':
          message = 'Password must be at least 6 characters.';
          break;
        case 'user-not-found':
        case 'wrong-password':
        case 'invalid-credential':
          message = 'Incorrect email or password.';
          break;
        case 'operation-not-allowed':
          message = 'Enable Email/Password in Firebase Console.';
          break;
        default:
          message = e.message ?? 'Authentication failed.';
      }

      showMessage(message);
    } catch (e) {
      showMessage('Error: $e');
    } finally {
      if (mounted) {
        setState(() => isLoading = false);
      }
    }
  }

  void showMessage(String message) {
    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }

  @override
  void dispose() {
    emailController.dispose();
    passwordController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('PetVision'),
        backgroundColor: Colors.teal,
        foregroundColor: Colors.white,
      ),
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 450),
            child: Column(
              children: [
                const Icon(
                  Icons.pets,
                  size: 75,
                  color: Colors.teal,
                ),
                const SizedBox(height: 20),
                Text(
                  isLogin ? 'Welcome Back!' : 'Create Account',
                  style: const TextStyle(
                    fontSize: 26,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 25),
                TextField(
                  controller: emailController,
                  keyboardType: TextInputType.emailAddress,
                  decoration: const InputDecoration(
                    labelText: 'Email Address',
                    prefixIcon: Icon(Icons.email),
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 15),
                TextField(
                  controller: passwordController,
                  obscureText: true,
                  decoration: const InputDecoration(
                    labelText: 'Password',
                    prefixIcon: Icon(Icons.lock),
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 20),
                SizedBox(
                  width: double.infinity,
                  height: 48,
                  child: ElevatedButton(
                    onPressed: isLoading ? null : authenticate,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.teal,
                      foregroundColor: Colors.white,
                    ),
                    child: isLoading
                        ? const CircularProgressIndicator(
                      color: Colors.white,
                    )
                        : Text(isLogin ? 'Login' : 'Sign Up'),
                  ),
                ),
                TextButton(
                  onPressed: isLoading
                      ? null
                      : () {
                    setState(() {
                      isLogin = !isLogin;
                    });
                  },
                  child: Text(
                    isLogin
                        ? "Don't have an account? Sign Up"
                        : 'Already have an account? Login',
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// ================= PET HOME =================

class PetHomePage extends StatefulWidget {
  final User user;

  const PetHomePage({
    super.key,
    required this.user,
  });

  @override
  State<PetHomePage> createState() => _PetHomePageState();
}

class _PetHomePageState extends State<PetHomePage> {
  final nameController = TextEditingController();
  final typeController = TextEditingController();

  Uint8List? selectedImageBytes;
  String? selectedImageName;

  bool isSaving = false;
  bool isCompressing = false;

  // ================= COMPRESS IMAGE =================

  Future<Uint8List> compressPetImage(
      Uint8List originalBytes,
      ) async {
    Uint8List compressed = originalBytes;

    final settings = [
      {'width': 1600, 'quality': 75},
      {'width': 1280, 'quality': 65},
      {'width': 1024, 'quality': 50},
    ];

    for (final setting in settings) {
      compressed = await FlutterImageCompress.compressWithList(
        originalBytes,
        minWidth: setting['width']!,
        minHeight: setting['width']!,
        quality: setting['quality']!,
        format: CompressFormat.jpeg,
        keepExif: false,
      );

      if (compressed.length <= 1024 * 1024) {
        break;
      }
    }

    if (compressed.isEmpty) {
      throw Exception('Image compression failed.');
    }

    return compressed;
  }

  // ================= PICK IMAGE =================

  Future<void> pickImage() async {
    try {
      final picker = ImagePicker();

      final image = await picker.pickImage(
        source: ImageSource.gallery,
      );

      if (image == null) return;

      setState(() => isCompressing = true);

      final originalBytes = await image.readAsBytes();

      final compressedBytes = kIsWeb
          ? originalBytes
          : await compressPetImage(originalBytes);

      if (!mounted) return;

      setState(() {
        selectedImageBytes = compressedBytes;
        selectedImageName =
        'pet_${DateTime.now().millisecondsSinceEpoch}.jpg';
        isCompressing = false;
      });
    } catch (e) {
      if (!mounted) return;

      setState(() => isCompressing = false);
      showMessage('Image selection error: $e');
    }
  }

  // ================= SAVE PET =================

  Future<void> savePet() async {
    final petName = nameController.text.trim();
    final petType = typeController.text.trim();

    if (petName.isEmpty || petType.isEmpty) {
      showMessage('Please enter pet name and type.');
      return;
    }

    if (selectedImageBytes == null) {
      showMessage('Please select a pet image.');
      return;
    }

    setState(() => isSaving = true);

    try {
      final imageUrl = await CloudinaryService.uploadImage(
        selectedImageBytes!,
        selectedImageName!,
      );

      await FirebaseFirestore.instance.collection('pets').add({
        'name': petName,
        'type': petType,
        'imageUrl': imageUrl,
        'ownerId': widget.user.uid,
        'createdAt': FieldValue.serverTimestamp(),
      });

      nameController.clear();
      typeController.clear();

      if (!mounted) return;

      setState(() {
        selectedImageBytes = null;
        selectedImageName = null;
      });

      showMessage('Pet saved successfully!');
    } catch (e) {
      showMessage('Pet save error: $e');
    } finally {
      if (mounted) {
        setState(() => isSaving = false);
      }
    }
  }

  // ================= OPEN AI ANALYSIS =================

  void openAIAnalysis({
    required String petId,
    required String petName,
    required String species,
  }) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => MediaUploadScreen(
          petId: petId,
          petName: petName,
          species: species,
        ),
      ),
    );
  }

  // ================= OPEN HISTORY =================

  void openHistory(String petId) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => BehavioralHistoryScreen(
          petId: petId,
        ),
      ),
    );
  }

  // ================= LOGOUT =================

  Future<void> logout() async {
    try {
      await FirebaseAuth.instance.signOut();
    } catch (e) {
      showMessage('Logout error: $e');
    }
  }

  void showMessage(String message) {
    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }

  @override
  void dispose() {
    nameController.dispose();
    typeController.dispose();
    super.dispose();
  }

  // ================= BUILD =================

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('PetVision - Pet Care'),
        backgroundColor: Colors.teal,
        foregroundColor: Colors.white,
        actions: [
          IconButton(
            onPressed: logout,
            icon: const Icon(Icons.logout),
            tooltip: 'Logout',
          ),
        ],
      ),
      body: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            const Text(
              'Add Your Pet',
              style: TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 8),
            Text('Logged in as: ${widget.user.email ?? ''}'),
            const SizedBox(height: 20),

            // IMAGE PICKER

            GestureDetector(
              onTap: (isSaving || isCompressing) ? null : pickImage,
              child: Container(
                height: 140,
                width: 140,
                decoration: BoxDecoration(
                  border: Border.all(
                    color: Colors.teal,
                    width: 2,
                  ),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: isCompressing
                    ? const Center(
                  child: CircularProgressIndicator(),
                )
                    : selectedImageBytes != null
                    ? ClipRRect(
                  borderRadius: BorderRadius.circular(10),
                  child: Image.memory(
                    selectedImageBytes!,
                    fit: BoxFit.cover,
                  ),
                )
                    : const Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      Icons.add_a_photo,
                      size: 40,
                      color: Colors.teal,
                    ),
                    Text('Select Pet Image'),
                  ],
                ),
              ),
            ),

            const SizedBox(height: 18),

            TextField(
              controller: nameController,
              enabled: !isSaving,
              decoration: const InputDecoration(
                labelText: 'Pet Name',
                prefixIcon: Icon(Icons.pets),
                border: OutlineInputBorder(),
              ),
            ),

            const SizedBox(height: 12),

            TextField(
              controller: typeController,
              enabled: !isSaving,
              decoration: const InputDecoration(
                labelText: 'Pet Type (Dog, Cat etc.)',
                prefixIcon: Icon(Icons.category),
                border: OutlineInputBorder(),
              ),
            ),

            const SizedBox(height: 15),

            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: isSaving || isCompressing
                    ? null
                    : savePet,
                child: isSaving
                    ? const CircularProgressIndicator()
                    : const Text('Upload Image & Save Pet'),
              ),
            ),

            const SizedBox(height: 20),

            const Text(
              'My Saved Pets',
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
              ),
            ),

            const SizedBox(height: 10),

            Expanded(
              child: StreamBuilder<
                  QuerySnapshot<Map<String, dynamic>>>(
                stream: FirebaseFirestore.instance
                    .collection('pets')
                    .where(
                  'ownerId',
                  isEqualTo: widget.user.uid,
                )
                    .snapshots(),
                builder: (context, snapshot) {
                  if (snapshot.hasError) {
                    return Center(
                      child: Text('Error: ${snapshot.error}'),
                    );
                  }

                  if (snapshot.connectionState ==
                      ConnectionState.waiting) {
                    return const Center(
                      child: CircularProgressIndicator(),
                    );
                  }

                  final pets = snapshot.data?.docs ?? [];

                  if (pets.isEmpty) {
                    return const Center(
                      child: Text('No pets added yet!'),
                    );
                  }

                  return ListView.builder(
                    itemCount: pets.length,
                    itemBuilder: (context, index) {
                      final petDocument = pets[index];
                      final pet = petDocument.data();

                      final imageUrl =
                          pet['imageUrl'] as String? ?? '';

                      final petName =
                          pet['name'] as String? ?? 'Pet';

                      final species =
                          pet['type'] as String? ?? 'Unknown';

                      return Card(
                        margin: const EdgeInsets.only(bottom: 10),
                        child: ListTile(
                          leading: imageUrl.isNotEmpty
                              ? ClipRRect(
                            borderRadius:
                            BorderRadius.circular(8),
                            child: Image.network(
                              imageUrl,
                              width: 55,
                              height: 55,
                              fit: BoxFit.cover,
                              errorBuilder: (_, __, ___) =>
                              const Icon(Icons.pets),
                            ),
                          )
                              : const Icon(Icons.pets),

                          title: Text(petName),
                          subtitle: Text(species),

                          onTap: () {
                            openAIAnalysis(
                              petId: petDocument.id,
                              petName: petName,
                              species: species,
                            );
                          },

                          trailing: PopupMenuButton<String>(
                            onSelected: (value) {
                              if (value == 'analyze') {
                                openAIAnalysis(
                                  petId: petDocument.id,
                                  petName: petName,
                                  species: species,
                                );
                              } else if (value == 'history') {
                                openHistory(petDocument.id);
                              }
                            },
                            itemBuilder: (_) => const [
                              PopupMenuItem(
                                value: 'analyze',
                                child: Text('AI Analysis'),
                              ),
                              PopupMenuItem(
                                value: 'history',
                                child: Text('Behaviour History'),
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}