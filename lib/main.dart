import 'package:pet_vision/services/local_reminder_notification_service.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:pet_vision/screens/vaccination/vaccination_screens.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:firebase_app_check/firebase_app_check.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';

import 'package:pet_vision/firebase_options.dart';
import 'package:pet_vision/theme/petvision_theme.dart';

import 'package:pet_vision/providers/auth_provider.dart' as pv_auth;
import 'package:pet_vision/providers/pet_profile.dart';
import 'package:pet_vision/providers/remainder_provider.dart';
import 'package:pet_vision/providers/ai_analysis_provider.dart';
import 'package:pet_vision/providers/navigation_provider.dart';
import 'package:pet_vision/providers/role_provider.dart';
import 'package:pet_vision/screens/roles/role_screen.dart' as role_screen;
import 'package:pet_vision/screens/auth/login_screen.dart' as login_screen;

import 'package:pet_vision/screens/auth/splash_screen.dart';
import 'package:pet_vision/screens/pet/add_pet_screen.dart';
import 'package:pet_vision/screens/pet/pet_profile_screen.dart';
import 'package:pet_vision/screens/care/care_tips_screen.dart';
import 'package:pet_vision/screens/profile/profile_screens.dart';
import 'package:pet_vision/screens/pet_owner/pet_owner_marketplace_screen.dart';
import 'package:pet_vision/screens/disease_analysis_screen.dart';
import 'package:pet_vision/screens/food_recommendation_screen.dart';
import 'package:pet_vision/screens/ai_analysis/media_upload_screen.dart';
import 'package:pet_vision/screens/ai_analysis/behavior_pet_selection_screen.dart';
import 'package:pet_vision/screens/ai_analysis/behavioral_history_screen.dart';
import 'package:pet_vision/screens/notifications/notifications_screen.dart';
import 'package:pet_vision/screens/vet_finder/find_vet_screen.dart';
import 'package:pet_vision/screens/health/health_tracking_module.dart';
// =====================================================
// GLOBAL NAVIGATOR KEY
// =====================================================

final GlobalKey<NavigatorState> petVisionNavigatorKey =
GlobalKey<NavigatorState>();

// =====================================================
// LOCAL NOTIFICATION CONFIGURATION
// =====================================================

final FlutterLocalNotificationsPlugin localNotifications =
FlutterLocalNotificationsPlugin();

const AndroidNotificationChannel petVisionChannel =
AndroidNotificationChannel(
  'petvision_notifications',
  'PetVision Notifications',
  description: 'Notifications for PetVision pet care updates.',
  importance: Importance.high,
);

// =====================================================
// FCM BACKGROUND HANDLER
// =====================================================

@pragma('vm:entry-point')
Future<void> firebaseMessagingBackgroundHandler(
    RemoteMessage message) async {
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );

  debugPrint('PetVision: Background notification received');
  debugPrint('Title: ${message.notification?.title}');
  debugPrint('Body: ${message.notification?.body}');
}

// =====================================================
// FCM SERVICE
// =====================================================

class FcmService {
  FcmService._();

  static bool _initialized = false;

  static Future<void> initialize() async {
    if (_initialized || kIsWeb) return;
    _initialized = true;

    try {
      // Local notification initialization
      const androidSettings =
      AndroidInitializationSettings('@mipmap/ic_launcher');

      const iosSettings = DarwinInitializationSettings();

      const initializationSettings = InitializationSettings(
        android: androidSettings,
        iOS: iosSettings,
      );

      await localNotifications.initialize(
        settings: initializationSettings,
        onDidReceiveNotificationResponse: (response) {
          _openNotifications();
        },
      );

      // Create Android notification channel
      final androidPlugin = localNotifications
          .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin>();

      await androidPlugin?.createNotificationChannel(
        petVisionChannel,
      );

      // Ask user for notification permission
      await FirebaseMessaging.instance.requestPermission(
        alert: true,
        badge: true,
        sound: true,
      );

      // iOS foreground notification presentation
      await FirebaseMessaging.instance
          .setForegroundNotificationPresentationOptions(
        alert: true,
        badge: true,
        sound: true,
      );

      // Foreground message listener
      FirebaseMessaging.onMessage.listen((RemoteMessage message) async {
        debugPrint('PetVision: Foreground notification received');

        final title = message.notification?.title ??
            message.data['title']?.toString() ??
            'PetVision';

        final body = message.notification?.body ??
            message.data['body']?.toString() ??
            'You have a new notification.';

        await localNotifications.show(
          id: message.hashCode,
          title: title,
          body: body,
          notificationDetails: const NotificationDetails(
            android: AndroidNotificationDetails(
              'petvision_notifications',
              'PetVision Notifications',
              channelDescription:
              'Notifications for PetVision pet care updates.',
              importance: Importance.max,
              priority: Priority.high,
              icon: '@mipmap/ic_launcher',
            ),
            iOS: DarwinNotificationDetails(),
          ),
          payload: 'notifications',
        );
      });

      // App opened from background notification
      FirebaseMessaging.onMessageOpenedApp.listen((message) {
        _openNotifications();
      });

      // App launched from terminated state by notification
      final initialMessage =
      await FirebaseMessaging.instance.getInitialMessage();

      if (initialMessage != null) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          _openNotifications();
        });
      }

      // Save FCM token for signed-in user
      FirebaseAuth.instance.authStateChanges().listen((user) {
        if (user != null) {
          _saveToken(user.uid);
        }
      });

      // Update token whenever it refreshes
      FirebaseMessaging.instance.onTokenRefresh.listen((token) {
        final user = FirebaseAuth.instance.currentUser;
        if (user != null) {
          _saveToken(user.uid, token: token);
        }
      });

      debugPrint('PetVision FCM initialized successfully');
    } catch (e, st) {
      debugPrint('PetVision FCM initialization error: $e');
      debugPrintStack(stackTrace: st);
    }
  }

  static Future<void> _saveToken(
      String uid, {
        String? token,
      }) async {
    try {
      final fcmToken =
          token ?? await FirebaseMessaging.instance.getToken();

      if (fcmToken == null || fcmToken.isEmpty) {
        debugPrint('PetVision: FCM token is empty');
        return;
      }

      await FirebaseFirestore.instance
          .collection('users')
          .doc(uid)
          .set({
        'fcmToken': fcmToken,
        'fcmTokenUpdatedAt': FieldValue.serverTimestamp(),
        'fcmPlatform': defaultTargetPlatform.name,
      }, SetOptions(merge: true));

      debugPrint('PetVision: FCM token saved');
    } catch (e, st) {
      debugPrint('PetVision: FCM token save error: $e');
      debugPrintStack(stackTrace: st);
    }
  }

  static void _openNotifications() {
    final navigator = petVisionNavigatorKey.currentState;

    if (navigator == null) {
      debugPrint('PetVision: Navigator is not ready yet');
      return;
    }

    navigator.push(
      MaterialPageRoute(
        builder: (_) => const NotificationsScreen(),
      ),
    );
  }
}

// =====================================================
// MAIN
// =====================================================

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  try {
    await Firebase.initializeApp(
      options: DefaultFirebaseOptions.currentPlatform,
    );

    // Initialize local reminder notifications only once.
    await LocalReminderNotificationService.initialize();

    // Register FCM background handler.
    if (!kIsWeb) {
      FirebaseMessaging.onBackgroundMessage(
        firebaseMessagingBackgroundHandler,
      );
    }

    // Firebase App Check.
    if (!kIsWeb &&
        defaultTargetPlatform == TargetPlatform.android) {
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

    // Initialize FCM separately.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      FcmService.initialize();
    });
  } catch (e, st) {
    debugPrint('Firebase Initialization Error: $e');
    debugPrintStack(stackTrace: st);

    runApp(
      MaterialApp(
        home: Scaffold(
          body: Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: SelectableText(
                'App Initialization Error:\n$e',
              ),
            ),
          ),
        ),
      ),
    );
  }
}



// =====================================================
// PETVISION APP
// =====================================================

class PetVisionApp extends StatelessWidget {
  const PetVisionApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider(
          create: (_) => pv_auth.AuthProvider(),
        ),
        ChangeNotifierProvider(create: (_) => PetProvider()),
        ChangeNotifierProvider(create: (_) => AIAnalysisProvider()),
        ChangeNotifierProvider(create: (_) => ReminderProvider()),
        ChangeNotifierProvider(create: (_) => NavigationProvider()),
        ChangeNotifierProvider(create: (_) => RoleProvider()),
      ],
      child: MaterialApp(
        navigatorKey: petVisionNavigatorKey,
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
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: const BorderSide(
                color: Color(0xFFE8E3F2),
              ),
            ),
          ),
          elevatedButtonTheme: ElevatedButtonThemeData(
            style: ElevatedButton.styleFrom(
              backgroundColor: pvPurple,
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(
                vertical: 14,
                horizontal: 18,
              ),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
              ),
            ),
          ),
        ),
        home: const AuthGate(),
      ),
    );
  }
}

// =====================================================
// AUTH GATE
// =====================================================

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

        final user = snapshot.data;

        if (user != null) {
          return _ConsultationNotificationBootstrap(
            key: ValueKey(user.uid),
            user: user,
          );
        }

        return login_screen.LoginScreen();
      },
    );
  }
}

// =====================================================
// CONSULTATION NOTIFICATION BOOTSTRAP
// =====================================================

class _ConsultationNotificationBootstrap
    extends StatefulWidget {
  final User user;

  const _ConsultationNotificationBootstrap({
    super.key,
    required this.user,
  });

  @override
  State<_ConsultationNotificationBootstrap> createState() =>
      _ConsultationNotificationBootstrapState();
}

class _ConsultationNotificationBootstrapState
    extends State<_ConsultationNotificationBootstrap> {

  late final ReminderProvider _reminderProvider;

  @override
  void initState() {
    super.initState();

    _reminderProvider = context.read<ReminderProvider>();

    _initializeConsultationNotifications();
  }

  Future<void> _initializeConsultationNotifications() async {
    try {
      // Get logged-in user's Firestore profile.
      final userDoc = await FirebaseFirestore.instance
          .collection('users')
          .doc(widget.user.uid)
          .get();

      if (!mounted) return;

      if (!userDoc.exists) {
        debugPrint(
          'Consultation notifications: user profile missing.',
        );
        return;
      }

      final data = userDoc.data() ?? {};

      final role = '${data['role'] ?? ''}'
          .trim()
          .toLowerCase();

      debugPrint(
        'PetVision logged-in user role: $role',
      );

      // Only Pet Owner and Veterinarian.
      if (role != 'pet_owner' && role != 'veterinarian') {
        debugPrint(
          'Consultation notifications disabled for role: $role',
        );
        return;
      }

      // Initialize local notifications.
      await LocalReminderNotificationService.initialize();

      if (!mounted) return;

      // Start appointment monitoring.
      await _reminderProvider.startConsultationNotifications(
        userId: widget.user.uid,
        role: role,
      );

      debugPrint(
        'Consultation notification monitoring started '
            'for ${widget.user.uid} ($role).',
      );
    } catch (e, st) {
      debugPrint(
        'Consultation notification initialization error: $e',
      );
      debugPrintStack(stackTrace: st);
    }
  }

  @override
  Widget build(BuildContext context) {
    // Existing role-based navigation remains unchanged.
    return role_screen.RoleGate(user: widget.user);
  }

  @override
  void dispose() {
    // Stop monitoring when this logged-in user leaves AuthGate.
    _reminderProvider.stopConsultationNotifications();

    super.dispose();
  }
}


// =====================================================
// LOADING AND ERROR
// =====================================================

class _LoadingPage extends StatelessWidget {
  const _LoadingPage();

  @override
  Widget build(BuildContext context) => const Scaffold(
    body: Center(
      child: CircularProgressIndicator(color: pvPurple),
    ),
  );
}

class _ErrorPage extends StatelessWidget {
  final String message;

  const _ErrorPage({required this.message});

  @override
  Widget build(BuildContext context) => Scaffold(
    body: Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Text(message),
      ),
    ),
  );
}

// =====================================================
// PET OWNER SHELL
// =====================================================

// =====================================================
// PET OWNER SHELL
// =====================================================
// =====================================================
// PET OWNER SHELL
// =====================================================

class PetVisionShell extends StatefulWidget {
  final User user;

  const PetVisionShell({super.key, required this.user});

  @override
  State<PetVisionShell> createState() => _PetVisionShellState();
}

class _PetVisionShellState extends State<PetVisionShell> {
  @override
  Widget build(BuildContext context) {
    final navigationProvider =
    context.watch<NavigationProvider>();

    final index = navigationProvider.selectedIndex;

    final pages = [
      _DashboardPage(
        user: widget.user,
        onBell: () {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) => const NotificationsScreen(),
            ),
          );
        },
      ),
      _MyPetsPage(user: widget.user),
      const FindVetScreen(),
      const PetOwnerMarketplaceScreen(
        initialIndex: 1,
      ),
      _ProfilePage(user: widget.user),
    ];

    return PopScope(
      canPop: index == 0,
      onPopInvokedWithResult: (didPop, result) {
        if (!didPop && index != 0) {
          context.read<NavigationProvider>().select(0);
        }
      },
      child: Scaffold(
        body: SafeArea(
          child: IndexedStack(
            index: index,
            children: pages,
          ),
        ),
        bottomNavigationBar: NavigationBar(
          selectedIndex: index,
          onDestinationSelected: (v) {
            context.read<NavigationProvider>().select(v);
          },
          backgroundColor: Colors.white,
          indicatorColor: pvLavender,
          destinations: const [
            NavigationDestination(
              icon: Icon(Icons.home_outlined),
              selectedIcon: Icon(Icons.home),
              label: 'Home',
            ),
            NavigationDestination(
              icon: Icon(Icons.pets_outlined),
              selectedIcon: Icon(Icons.pets),
              label: 'My Pets',
            ),
            NavigationDestination(
              icon: Icon(Icons.local_hospital_outlined),
              selectedIcon: Icon(Icons.local_hospital),
              label: 'Vet Services',
            ),
            NavigationDestination(
              icon: Icon(Icons.content_cut_outlined),
              selectedIcon: Icon(Icons.content_cut),
              label: 'Grooming & Boarding',
            ),
            NavigationDestination(
              icon: Icon(Icons.person_outline),
              selectedIcon: Icon(Icons.person),
              label: 'Profile',
            ),
          ],
        ),
      ),
    );
  }
}

// =====================================================
// DASHBOARD
// =====================================================

class _DashboardPage extends StatelessWidget {
  final User user;
  final VoidCallback onBell;

  const _DashboardPage({
    required this.user,
    required this.onBell,
  });

  void _openAIAnalysis(BuildContext context) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => const _AIAnalysisScreen(),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 22, 20, 28),
      children: [
        // HEADER - NO MENU BUTTON
        Row(
          children: [
            const Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'PETVISION',
                    style: TextStyle(
                      letterSpacing: 2,
                      color: pvPurple,
                      fontWeight: FontWeight.w900,
                      fontSize: 12,
                    ),
                  ),
                  SizedBox(height: 6),
                  Text(
                    'Hello Pet Owner!',
                    style: TextStyle(
                      fontSize: 25,
                      fontWeight: FontWeight.w800,
                      color: pvInk,
                    ),
                  ),
                  SizedBox(height: 3),
                  Text(
                    'Let’s care for your best friend.',
                    style: TextStyle(
                      color: Colors.black54,
                      fontSize: 13,
                    ),
                  ),
                ],
              ),
            ),

            // NOTIFICATIONS
            CircleAvatar(
              radius: 25,
              backgroundColor: pvLavender,
              child: IconButton(
                tooltip: 'Notifications',
                onPressed: onBell,
                icon: const Icon(
                  Icons.notifications_none_rounded,
                  color: pvPurple,
                ),
              ),
            ),
          ],
        ),

        const SizedBox(height: 24),

        // WELCOME BANNER
        Container(
          padding: const EdgeInsets.symmetric(
            horizontal: 20,
            vertical: 23,
          ),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                Color(0xFF987CE5),
                Color(0xFF674AB9),
                Color(0xFF52369D),
              ],
            ),
            borderRadius: BorderRadius.circular(24),
            boxShadow: [
              BoxShadow(
                color: pvPurple.withOpacity(0.16),
                blurRadius: 16,
                offset: const Offset(0, 7),
              ),
            ],
          ),
          child: Row(
            children: [
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Smart Care.\nHealthy Paws.',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 23,
                        height: 1.25,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    SizedBox(height: 10),
                    Text(
                      'Everything your pet needs, '
                          'all in one place.',
                      style: TextStyle(
                        color: Colors.white70,
                        fontSize: 13,
                        height: 1.5,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              Container(
                height: 85,
                width: 85,
                decoration: BoxDecoration(
                  color: Colors.white.withOpacity(0.15),
                  borderRadius: BorderRadius.circular(23),
                ),
                child: const Icon(
                  Icons.pets_rounded,
                  size: 53,
                  color: Colors.white,
                ),
              ),
            ],
          ),
        ),

        const SizedBox(height: 27),

        // QUICK ACCESS
        const Text(
          'Quick Access',
          style: TextStyle(
            fontSize: 19,
            fontWeight: FontWeight.bold,
            color: pvInk,
          ),
        ),

        const SizedBox(height: 16),

        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            _AccessItem(
              icon: Icons.psychology_outlined,
              label: 'AI Analysis',
              onTap: () => _openAIAnalysis(context),
            ),

            _AccessItem(
              icon: Icons.favorite_border,
              label: 'Health',
              onTap: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => HealthTrackingScreen(
                      ownerId: user.uid,
                    ),
                  ),
                );
              },
            ),

            _AccessItem(
              icon: Icons.lightbulb_outline,
              label: 'Care Tips',
              onTap: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => const CareTipsScreen(),
                  ),
                );
              },
            ),
          ],
        ),
      ],
    );
  }
}

// =====================================================
// AI ANALYSIS SCREEN
// =====================================================

class _AIAnalysisScreen extends StatelessWidget {
  const _AIAnalysisScreen();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFFAF9FE),
      appBar: AppBar(
        title: const Text(
          'AI Analysis',
          style: TextStyle(
            fontWeight: FontWeight.bold,
            color: pvInk,
          ),
        ),
        backgroundColor: const Color(0xFFFAF9FE),
        foregroundColor: pvPurple,
        elevation: 0,
      ),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [
                  Color(0xFF8769DA),
                  Color(0xFF5E43AE),
                ],
              ),
              borderRadius: BorderRadius.circular(22),
            ),
            child: const Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Smart Pet Analysis',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      SizedBox(height: 7),
                      Text(
                        'Choose an AI feature to understand and care for your pet better.',
                        style: TextStyle(
                          color: Colors.white70,
                          height: 1.4,
                        ),
                      ),
                    ],
                  ),
                ),
                SizedBox(width: 12),
                Icon(
                  Icons.psychology,
                  color: Colors.white,
                  size: 48,
                ),
              ],
            ),
          ),
          const SizedBox(height: 25),
          const Text(
            'Choose Analysis',
            style: TextStyle(
              fontSize: 19,
              fontWeight: FontWeight.bold,
              color: pvInk,
            ),
          ),
          const SizedBox(height: 15),
          _AIAnalysisOption(
            icon: Icons.health_and_safety_outlined,
            title: 'AI Disease Analysis',
            subtitle: 'Analyze your pet’s skin health.',
            onTap: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => const DiseaseAnalysisScreen(),
                ),
              );
            },
          ),
          const SizedBox(height: 14),
          _AIAnalysisOption(
            icon: Icons.pets_outlined,
            title: 'AI Behavioral Analysis',
            subtitle: 'Understand your pet’s behavior.',
            onTap: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) =>
                  const BehaviorPetSelectionScreen(),
                ),
              );
            },
          ),
          const SizedBox(height: 14),
          _AIAnalysisOption(
            icon: Icons.restaurant_menu,
            title: 'AI Food Recommendation',
            subtitle: 'Get personalized food recommendations.',
            onTap: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) =>
                  const FoodRecommendationScreen(),
                ),
              );
            },
          ),
        ],
      ),
    );
  }
}

// =====================================================
// AI OPTION CARD
// =====================================================

class _AIAnalysisOption extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  const _AIAnalysisOption({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      color: Colors.white,
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: const BorderSide(color: Color(0xFFECE8F4)),
      ),
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 12,
        ),
        leading: Container(
          height: 50,
          width: 50,
          decoration: BoxDecoration(
            color: pvLavender,
            borderRadius: BorderRadius.circular(15),
          ),
          child: Icon(icon, color: pvPurple, size: 27),
        ),
        title: Text(
          title,
          style: const TextStyle(
            fontWeight: FontWeight.bold,
            color: pvInk,
          ),
        ),
        subtitle: Padding(
          padding: const EdgeInsets.only(top: 5),
          child: Text(
            subtitle,
            style: const TextStyle(
              color: Colors.black54,
              fontSize: 12,
            ),
          ),
        ),
        trailing: const Icon(
          Icons.arrow_forward_ios,
          size: 16,
          color: pvPurple,
        ),
        onTap: onTap,
      ),
    );
  }
}

// =====================================================
// QUICK ACCESS ITEM
// =====================================================

class _AccessItem extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onTap;

  const _AccessItem({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: SizedBox(
        width: 76,
        child: Column(
          children: [
            Container(
              width: 58,
              height: 58,
              decoration: BoxDecoration(
                color: pvLavender,
                borderRadius: BorderRadius.circular(18),
              ),
              child: Icon(
                icon,
                color: pvPurple,
                size: 28,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              label,
              textAlign: TextAlign.center,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w600,
                color: pvInk,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// =====================================================
// MY PETS PAGE
// =====================================================

class _MyPetsPage extends StatelessWidget {
  final User user;

  const _MyPetsPage({required this.user});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'My Pets',
            style: TextStyle(
              fontSize: 27,
              fontWeight: FontWeight.w800,
              color: pvInk,
            ),
          ),
          const SizedBox(height: 5),
          const Text(
            'Your lovely companions.',
            style: TextStyle(color: Colors.black54),
          ),
          const SizedBox(height: 14),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton.icon(
              onPressed: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => AddPetScreen(user: user),
                  ),
                );
              },
              icon: const Icon(Icons.add),
              label: const Text('Add New Pet'),
            ),
          ),
          const SizedBox(height: 12),
          Expanded(
            child: _PetList(ownerId: user.uid),
          ),
        ],
      ),
    );
  }
}

// =====================================================
// PET LIST
// =====================================================

class _PetList extends StatelessWidget {
  final String ownerId;
  final bool compact;

  const _PetList({
    required this.ownerId,
    this.compact = false,
  });

  void openAnalysis(
      BuildContext context,
      String id,
      String name,
      String species,
      ) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => MediaUploadScreen(
          petId: id,
          petName: name,
          species: species,
        ),
      ),
    );
  }

  void openHistory(BuildContext context, String id) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => BehavioralHistoryScreen(petId: id),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: context.read<PetProvider>().watchPets(ownerId),
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return Center(
            child: Text('Could not load pets: ${snapshot.error}'),
          );
        }

        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(
            child: CircularProgressIndicator(color: pvPurple),
          );
        }

        final docs = snapshot.data?.docs ?? [];

        if (docs.isEmpty) return const _EmptyPets();

        return ListView.separated(
          shrinkWrap: compact,
          physics: compact
              ? const NeverScrollableScrollPhysics()
              : null,
          itemCount: docs.length,
          separatorBuilder: (_, __) =>
          const SizedBox(height: 10),
          itemBuilder: (context, i) {
            final doc = docs[i];
            final data = doc.data();

            final name = data['name'] as String? ?? 'My Pet';
            final species = data['type'] as String? ?? 'Pet';
            final imageUrl = data['imageUrl'] as String? ?? '';

            return Card(
              color: Colors.white,
              elevation: 0,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(18),
                side: const BorderSide(
                  color: Color(0xFFECE8F4),
                ),
              ),
              child: ListTile(
                contentPadding: const EdgeInsets.all(10),
                leading: ClipRRect(
                  borderRadius: BorderRadius.circular(13),
                  child: imageUrl.isNotEmpty
                      ? Image.network(
                    imageUrl,
                    width: 58,
                    height: 58,
                    fit: BoxFit.cover,
                    errorBuilder: (_, __, ___) =>
                    const _PetIcon(),
                  )
                      : const _PetIcon(),
                ),
                title: Text(
                  name,
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                  ),
                ),
                subtitle: Text(species),
                onTap: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => PetProfileScreen(
                        petId: doc.id,
                        petName: name,
                        species: species,
                        imageUrl: imageUrl,
                      ),
                    ),
                  );
                },
                trailing: PopupMenuButton<String>(
                  onSelected: (v) {
                    if (v == 'ai') {
                      openAnalysis(
                        context,
                        doc.id,
                        name,
                        species,
                      );
                    }

                    if (v == 'history') {
                      openHistory(context, doc.id);
                    }
                  },
                  itemBuilder: (_) => const [
                    PopupMenuItem(
                      value: 'ai',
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
    );
  }
}

// =====================================================
// PET ICON AND EMPTY STATE
// =====================================================

class _PetIcon extends StatelessWidget {
  const _PetIcon();

  @override
  Widget build(BuildContext context) => Container(
    width: 58,
    height: 58,
    color: pvLavender,
    child: const Icon(
      Icons.pets,
      color: pvPurple,
      size: 30,
    ),
  );
}

class _EmptyPets extends StatelessWidget {
  const _EmptyPets();

  @override
  Widget build(BuildContext context) => const Center(
    child: Padding(
      padding: EdgeInsets.all(24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          CircleAvatar(
            radius: 38,
            backgroundColor: pvLavender,
            child: Icon(
              Icons.pets,
              color: pvPurple,
              size: 38,
            ),
          ),
          SizedBox(height: 12),
          Text(
            'No pets added yet',
            style: TextStyle(
              fontSize: 17,
              fontWeight: FontWeight.bold,
            ),
          ),
          SizedBox(height: 5),
          Text(
            'Add your first pet to get started.',
            style: TextStyle(color: Colors.black54),
          ),
        ],
      ),
    ),
  );
}

// =====================================================
// PROFILE PAGE
// =====================================================

class _ProfilePage extends StatelessWidget {
  final User user;

  const _ProfilePage({required this.user});

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        const SizedBox(height: 18),
        const CircleAvatar(
          radius: 43,
          backgroundColor: pvLavender,
          child: Icon(
            Icons.person,
            color: pvPurple,
            size: 45,
          ),
        ),
        const SizedBox(height: 14),
        Text(
          user.displayName?.isNotEmpty == true
              ? user.displayName!
              : 'Pet Parent',
          textAlign: TextAlign.center,
          style: const TextStyle(
            fontSize: 23,
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 5),
        Text(
          user.email ?? '',
          textAlign: TextAlign.center,
          style: const TextStyle(color: Colors.black54),
        ),
        const SizedBox(height: 26),
        _ProfileTile(
          icon: Icons.person_outline,
          title: 'Account information',
          onTap: () => Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) => const AccountInfoScreen(),
            ),
          ),
        ),
        _ProfileTile(
          icon: Icons.security_outlined,
          title: 'Privacy & security',
          onTap: () => Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) => const PrivacySecurityScreen(),
            ),
          ),
        ),
        _ProfileTile(
          icon: Icons.help_outline,
          title: 'Help & support',
          onTap: () => Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) => const HelpSupportScreen(),
            ),
          ),
        ),
        const SizedBox(height: 16),
        OutlinedButton.icon(
          onPressed: () =>
              context.read<pv_auth.AuthProvider>().signOut(),
          icon: const Icon(Icons.logout),
          label: const Text('Log Out'),
          style: OutlinedButton.styleFrom(
            foregroundColor: Colors.redAccent,
            padding: const EdgeInsets.all(14),
          ),
        ),
      ],
    );
  }
}

// =====================================================
// PROFILE TILE
// =====================================================

class _ProfileTile extends StatelessWidget {
  final IconData icon;
  final String title;
  final VoidCallback onTap;

  const _ProfileTile({
    required this.icon,
    required this.title,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) => Card(
    color: Colors.white,
    elevation: 0,
    child: ListTile(
      leading: Icon(icon, color: pvPurple),
      title: Text(title),
      trailing: const Icon(Icons.chevron_right),
      onTap: onTap,
    ),
  );
}

