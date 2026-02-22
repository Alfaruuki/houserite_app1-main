import 'package:flutter/material.dart';
import 'package:houseriteapp/homePage.dart';
import 'package:houseriteapp/landingPage.dart';
import 'package:houseriteapp/loginPage.dart';
import 'package:houseriteapp/SignupPage.dart';
import 'package:houseriteapp/aboutPage.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:houseriteapp/adminDashboardPage.dart';
import 'package:houseriteapp/apartmentDetailPage.dart';
import 'package:houseriteapp/savedPage.dart';
import 'package:houseriteapp/CheckoutPage.dart';
import 'package:houseriteapp/AdminConversationsPage.dart';
import 'package:houseriteapp/AdminUsersPage.dart';
import 'package:houseriteapp/AdminPropertyPage.dart';
import 'package:houseriteapp/AdminAnalyticsPage.dart';
import 'package:houseriteapp/AdminSettingsPage.dart';
import 'package:provider/provider.dart';
import 'package:houseriteapp/ThemeProvider.dart';
import 'package:houseriteapp/termsofservicepage.dart';
import 'package:houseriteapp/privacypolicypage.dart';
import 'package:houseriteapp/careerpage.dart';
import 'package:houseriteapp/MessagesPage.dart';
import 'package:houseriteapp/AdminCareersManagementPage.dart';
import 'package:houseriteapp/careerpage2.dart';
import 'package:houseriteapp/PasswordResetScreen.dart';
import 'package:houseriteapp/forgetPassword.dart';
import 'package:houseriteapp/EnterCodeScreen.dart';
import 'package:houseriteapp/AdminBlogManagementPage.dart';


void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await Supabase.initialize(
    url: 'https://oloizdmrmfolvpbucyya.supabase.co',
    anonKey: 'eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJzdXBhYmFzZSIsInJlZiI6Im9sb2l6ZG1ybWZvbHZwYnVjeXlhIiwicm9sZSI6ImFub24iLCJpYXQiOjE3NTQ3NDI4NjIsImV4cCI6MjA3MDMxODg2Mn0.ODoMXwZLhUZwZ1D5Aq7vIevo0CYDVp9It06vztDNgfE',
  );

  runApp(const HouseriteApp());
}

class HouseriteApp extends StatefulWidget {
  const HouseriteApp({super.key});

  @override
  State<HouseriteApp> createState() => _HouseriteAppState();
}

class _HouseriteAppState extends State<HouseriteApp> with WidgetsBindingObserver {
  final SupabaseClient supabase = Supabase.instance.client;
  bool _isLoading = true;
  String? _initialRoute;
  // Remove the StreamSubscription for uni_links

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _initApp();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    // Remove the stream cancellation
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    // Remove deep link checking on app resume
    // if (state == AppLifecycleState.resumed) {
    //   _checkDeepLinks();
    // }
  }

  Future<void> _initApp() async {
    await _checkAuthState();
    _setupAuthListener();
    // Remove deep link setup
  }

  // REMOVE the entire _checkDeepLinks method
  // REMOVE the entire _handleDeepLink method
  // REMOVE the entire _setupDeepLinkListener method

  Future<void> _checkAuthState() async {
    try {
      final currentSession = supabase.auth.currentSession;
      final currentUser = supabase.auth.currentUser;

      if (currentSession != null && currentUser != null) {
        // Check if this looks like a password recovery session
        final isEmailConfirmed = currentUser.emailConfirmedAt != null;

        // For password recovery, we'll rely more on auth events
        // But we can also check if the user just signed in
        final now = DateTime.now();
        DateTime? sessionCreatedAt;

        // Try to get session creation time from expires_at (1 hour before expiry)
        if (currentSession.expiresAt != null) {
          // Convert timestamp (seconds) to DateTime
          final expiresAt = DateTime.fromMillisecondsSinceEpoch(currentSession.expiresAt! * 1000);
          // Estimate creation time (session lasts 1 hour)
          sessionCreatedAt = expiresAt.subtract(Duration(hours: 1));
        }

        // If email is not confirmed and session is very new, it might be a recovery
        if (!isEmailConfirmed && sessionCreatedAt != null) {
          final sessionAge = now.difference(sessionCreatedAt);
          if (sessionAge.inMinutes < 10) {
            print('Possible password recovery session detected - session age: ${sessionAge.inMinutes} minutes');
            setState(() {
              _initialRoute = '/reset-password';
              _isLoading = false;
            });
            return;
          }
        }

        // Normal login flow
        final userData = await supabase
            .from('profiles')
            .select('is_admin')
            .eq('id', currentUser.id)
            .maybeSingle();

        final isAdmin = userData?['is_admin'] ?? false;

        setState(() {
          _initialRoute = isAdmin ? '/admin/dashboard' : '/home';
          _isLoading = false;
        });
      } else {
        // No existing session, go to landing page
        setState(() {
          _initialRoute = '/';
          _isLoading = false;
        });
      }
    } catch (e) {
      print('Error checking auth state: $e');
      setState(() {
        _initialRoute = '/';
        _isLoading = false;
      });
    }
  }

  void _setupAuthListener() {
    supabase.auth.onAuthStateChange.listen((AuthState data) {
      final event = data.event;
      final session = data.session;

      print('Auth state changed: $event');

      // Handle password recovery specifically
      if (event == AuthChangeEvent.passwordRecovery) {
        print('Password recovery event detected - navigating to reset screen');

        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted && ModalRoute.of(context)?.settings.name != '/reset-password') {
            Navigator.pushNamedAndRemoveUntil(
              context,
              '/reset-password',
                  (route) => false,
            );
          }
        });
      }

      // Also handle SIGNED_IN event for password recovery flow
      if (event == AuthChangeEvent.signedIn) {
        final user = supabase.auth.currentUser;
        if (user != null) {
          // Check if this is a password recovery session
          // Password recovery often creates a session without email confirmation
          if (user.emailConfirmedAt == null) {
            print('New session without email confirmation - might be recovery');

            // Delay to ensure navigation is ready
            Future.delayed(Duration(seconds: 1), () {
              if (mounted && ModalRoute.of(context)?.settings.name != '/reset-password') {
                Navigator.pushNamedAndRemoveUntil(
                  context,
                  '/reset-password',
                      (route) => false,
                );
              }
            });
          }
        }
      }
    });
  }

  // Helper method to get user email
  Future<String> _getUserEmail() async {
    try {
      final user = supabase.auth.currentUser;
      if (user != null) {
        if (user.email != null && user.email!.isNotEmpty) {
          return user.email!;
        }

        final userData = await supabase
            .from('profiles')
            .select('email')
            .eq('id', user.id)
            .maybeSingle();

        if (userData != null && userData['email'] != null) {
          return userData['email'];
        }
      }
      return 'user@example.com';
    } catch (e) {
      print('Error getting user email: $e');
      return 'user@example.com';
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return MaterialApp(
        home: Scaffold(
          backgroundColor: Colors.white,
          body: Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                CircularProgressIndicator(),
                SizedBox(height: 20),
                Text(
                  'Houserite',
                  style: TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.bold,
                    color: Colors.blue,
                  ),
                ),
                SizedBox(height: 10),
                Text(
                  'Loading...',
                  style: TextStyle(
                    fontSize: 16,
                    color: Colors.grey[600],
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    }

    return ChangeNotifierProvider(
      create: (_) => ThemeProvider(),
      child: Consumer<ThemeProvider>(
        builder: (context, themeProvider, child) {
          return MaterialApp(
            title: "Houserite",
            theme: ThemeData.light(),
            darkTheme: ThemeData.dark(),
            themeMode: themeProvider.themeMode,
            initialRoute: _initialRoute ?? '/',
            routes: {
              '/': (context) => const LandingPage(),
              '/login': (context) => const LoginPage(),
              '/termsOfService': (context) => const TermsOfServiceScreen(),
              '/forgot-password': (context) => const ForgotPasswordPage(), // ADD THIS LINE
              '/enter-code': (context) {
                final args = ModalRoute.of(context)!.settings.arguments as Map<String, dynamic>;
                return EnterCodeScreen(email: args['email']);
              },
              '/privacyPolicy': (context) => const PrivacyPolicyScreen(),
              '/careers': (context) => const CareersScreen(),
              '/careers2': (context) => const CareersScreen2(),
              '/signup': (context) => const SignupPage(),
              '/home': (context) => const HomePage(),
              '/messages': (context) => const MessagesPage(),
              '/about': (context) => const AboutPage(),
              '/admin/dashboard': (context) => const AdminDashboard(),
              '/admin/conversations': (context) => const AdminConversationsPage(),
              '/admin/users': (context) => const AdminUsersPage(),
              '/admin/properties': (context) => const AdminPropertiesPage(),
              '/admin/analytics': (context) => const AdminAnalyticsPage(),
              '/admin/settings': (context) => const AdminSettingsPage(),
              '/admin/careers': (context) => const AdminCareersManagement(),
              '/admin/blog': (context) => const AdminBlogManagementPage(),
            },
            onGenerateRoute: (settings) {
              if (settings.name == '/apartmentDetail') {
                final args = settings.arguments as Map<String, dynamic>;
                return MaterialPageRoute(
                  builder: (context) => ApartmentDetailPage(
                    imageUrls: List<String>.from(args['imageUrls'] ?? []),
                    price: args['price'] ?? '',
                    basePrice: args['basePrice'] ?? args['price'] ?? '',
                    houseriteCharges: args['houseriteCharges'] ?? '0',
                    description: args['description'] ?? '',
                    location: args['location'] ?? '',
                    title: args['title'] ?? '',
                    propertyId: args['propertyId'] ?? '',
                    amenities: (args['amenities'] as List<dynamic>?)?.cast<String>() ?? [],
                    size: args['size'] ?? 0,
                    bedrooms: args['bedrooms'] ?? 0,
                    bathrooms: args['bathrooms'] ?? 0,
                    propertyType: args['propertyType'] ?? 'Property',
                    viewsCount: (args['viewsCount'] as int?) ?? 0,
                  ),
                );
              } else if (settings.name == '/saved') {
                final args = settings.arguments as Map<String, dynamic>? ?? {};
                return MaterialPageRoute(
                  builder: (context) => SavedPage(
                    favorites: args['favorites'] ?? {},
                  ),
                );
              } else if (settings.name == '/checkout') {
                final args = settings.arguments as Map<String, dynamic>;
                return MaterialPageRoute(
                  builder: (context) => FutureBuilder<String>(
                    future: _getUserEmail(),
                    builder: (context, snapshot) {
                      if (snapshot.connectionState == ConnectionState.waiting) {
                        return Scaffold(
                          body: Center(child: CircularProgressIndicator()),
                        );
                      }
                      final userEmail = snapshot.data ?? 'user@example.com';
                      return CheckoutPage(
                        propertyImage: args['propertyImage'],
                        propertyTitle: args['propertyTitle'],
                        propertyPrice: args['propertyPrice'],
                        propertyLocation: args['propertyLocation'],
                        propertyId: args['propertyId'],
                      );
                    },
                  ),
                );
              }
              return null;
            },
          );
        },
      ),
    );
  }
}