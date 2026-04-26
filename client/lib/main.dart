import 'package:flutter/material.dart';
import 'package:houseriteapp/homePage.dart';
import 'package:houseriteapp/landingPage.dart';
import 'package:houseriteapp/features/auth/view/pages/loginPage.dart';
import 'package:houseriteapp/features/auth/view/pages/SignupPage.dart';
import 'package:houseriteapp/aboutPage.dart';
import 'package:houseriteapp/adminDashboardPage.dart';
import 'package:houseriteapp/AdminContentManagementPage.dart';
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
import 'package:houseriteapp/AdminBlogManagementPage.dart';
import 'package:houseriteapp/AdminFeedbackPage.dart';
import 'package:houseriteapp/features/auth/view/pages/forgetPassword.dart';
import 'package:houseriteapp/features/auth/view/pages/EnterCodeScreen.dart';
import 'package:houseriteapp/features/auth/view/pages/PasswordResetScreen.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:houseriteapp/Service/api_service.dart';
import 'package:firebase_core/firebase_core.dart';
import 'firebase_options.dart';
import 'package:houseriteapp/Service/notification_service.dart';
import 'package:app_links/app_links.dart';
import 'dart:async';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:in_app_update/in_app_update.dart';
import 'package:url_launcher/url_launcher.dart';

void main() async {
  debugPrint('🚀 App starting...');
  WidgetsFlutterBinding.ensureInitialized();
  debugPrint('🚀 Flutter binding initialized');
  
  // Run app immediately, initialize Firebase and notifications after
  runApp(const HouseriteApp());
  
  // Initialize after app starts (non-blocking)
  WidgetsBinding.instance.addPostFrameCallback((_) {
    _initializeServices();
  });
}

Future<void> _initializeServices() async {
  debugPrint('⚙️ Initializing services...');
  
  // Initialize Firebase
  try {
    await Firebase.initializeApp(
      options: DefaultFirebaseOptions.currentPlatform,
    );
    debugPrint('✅ Firebase initialized');
  } catch (e) {
    debugPrint('❌ Firebase error: $e');
  }
  
  // Initialize notifications
  try {
    await NotificationService.initializeNotifications();
    debugPrint('✅ Notifications initialized');
  } catch (e) {
    debugPrint('❌ Notification error: $e');
  }
}

class HouseriteApp extends StatefulWidget {
  const HouseriteApp({super.key});

  @override
  State<HouseriteApp> createState() => HouseriteAppState();
}

class HouseriteAppState extends State<HouseriteApp> {
  // Static instance for global access (for notification routing)
  static HouseriteAppState? instance;
  // ADD: Secure storage for JWT tokens
  final FlutterSecureStorage _secureStorage = const FlutterSecureStorage();
  bool _isLoading = true;
  String? _initialRoute;
  Map<String, dynamic>? _currentUser; // Store user data
  late StreamSubscription _deepLinkSubscription;
  final GlobalKey<NavigatorState> _navigatorKey = GlobalKey<NavigatorState>();

  @override
  void initState() {
    super.initState();
    instance = this;
    // Check auth state asynchronously (non-blocking)
    _checkAuthState();
    // Initialize deep link handling
    _initDeepLinkListener();
    // Check for mandatory app updates (Android Play Store installs)
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _checkForMandatoryUpdate();
    });
  }

  Future<void> _checkForMandatoryUpdate() async {
    if (kIsWeb || defaultTargetPlatform != TargetPlatform.android) {
      return;
    }

    try {
      final updateInfo = await InAppUpdate.checkForUpdate();

      if (updateInfo.updateAvailability == UpdateAvailability.updateAvailable) {
        if (updateInfo.immediateUpdateAllowed) {
          await InAppUpdate.performImmediateUpdate();
          return;
        }

        await _showForceUpdateDialog();
      }
    } catch (e) {
      debugPrint('⚠️ In-app update check failed: $e');
    }
  }

  Future<void> _showForceUpdateDialog() async {
    final context = _navigatorKey.currentContext;
    if (context == null) return;

    await showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) {
        return PopScope(
          canPop: false,
          child: AlertDialog(
            title: const Text('Update Required'),
            content: const Text(
              'A new version of Houserite is available. Please update to continue using the app.',
            ),
            actions: [
              ElevatedButton(
                onPressed: () async {
                  await _openPlayStoreForUpdate();
                },
                child: const Text('Update Now'),
              ),
            ],
          ),
        );
      },
    );
  }

  Future<void> _openPlayStoreForUpdate() async {
    final uri = Uri.parse('https://play.google.com/store/apps/details?id=com.houserite.app');
    await launchUrl(uri, mode: LaunchMode.externalApplication);
  }

  void _initDeepLinkListener() {
    // Listen for deep links from https://houserite.ng/property/{id}
    final appLinks = AppLinks();
    _deepLinkSubscription = appLinks.uriLinkStream.listen(
      (uri) {
        debugPrint('🔗 Deep link received: $uri');
        _handleDeepLink(uri.toString());
      },
      onError: (err) {
        debugPrint('Deep link error: $err');
      },
    );
  }

  void _handleDeepLink(String link) {
    debugPrint('🔗 Deep link received: $link');
    try {
      final uri = Uri.parse(link);
      debugPrint('🔗 URI scheme: ${uri.scheme}, host: ${uri.host}, path: ${uri.path}');
      
      // Handle both https://houserite.ng/property/{id} and houserite://property/{id}
      bool isPropertyLink = false;
      String? propertyId;
      
      if (uri.scheme == 'houserite' && uri.host == 'property') {
        // Custom scheme: houserite://property/{id}
        isPropertyLink = true;
        propertyId = uri.pathSegments.isNotEmpty ? uri.pathSegments[0] : null;
      } else if (uri.host.contains('houserite.ng') && uri.pathSegments.length >= 2 && uri.pathSegments[0] == 'property') {
        // Web link: https://houserite.ng/property/{id}
        isPropertyLink = true;
        propertyId = uri.pathSegments[1];
      }
      
      if (isPropertyLink && propertyId != null && propertyId.isNotEmpty) {
        debugPrint('🏠 Navigating to property: $propertyId');
        _navigatorKey.currentState?.pushNamed('/property/$propertyId');
      }
    } catch (e) {
      debugPrint('❌ Error parsing deep link: $e');
    }
  }

  @override
  void dispose() {
    instance = null;
    _deepLinkSubscription.cancel();
    super.dispose();
  }

  // Static method to route to homepage, prompting login if needed
  static Future<void> handleNotificationNavigationToHome() async {
    final state = HouseriteAppState.instance;
    if (state == null) return;
    final isLoggedIn = state._currentUser != null;
    final nav = state._navigatorKey.currentState;
    if (isLoggedIn) {
      nav?.pushNamedAndRemoveUntil('/home', (route) => false);
    } else {
      nav?.pushNamedAndRemoveUntil('/login', (route) => false);
    }
  }

  Future<void> _checkAuthState() async {
    try {
      debugPrint('🔐 Checking auth state…');
      // Proactively refresh the access token if it is expired/expiring
      final token = await ApiService.getValidToken();
      debugPrint('🔐 Token check: ${token != null ? 'valid' : 'none'}');
      
      if (token != null && token.isNotEmpty) {
        // 2. Validate token with FastAPI (optional - could skip for faster startup)
        // For now, we'll assume token is valid and fetch user data
        final userData = await _secureStorage.read(key: 'user_data');
        
        if (userData != null) {
          // Parse stored user data
          // In production, you should validate the token with your backend
          final Map<String, dynamic> user = {
            'is_admin': userData.contains('"is_admin":true'),
            'user_type': 'Buyer', // Default, parse from actual data
          };
          
          setState(() {
            _currentUser = user;
            _initialRoute = user['is_admin'] == true ? '/admin/dashboard' : '/home';
            _isLoading = false;
          });
          debugPrint('✅ User authenticated, route: ${_initialRoute}');
          return;
        }
      }
      
      // No valid token/session found
      debugPrint('❌ No auth token found, route: /');
      setState(() {
        _initialRoute = '/';
        _isLoading = false;
      });
      
    } catch (e) {
      debugPrint('❌ Error checking auth state: $e');
      setState(() {
        _initialRoute = '/';
        _isLoading = false;
      });
    }
  }

  // ADD: Getter to access current user
  Map<String, dynamic>? get currentUser => _currentUser;

  // ADD: Method to update auth state after login
  Future<void> updateAuthState(Map<String, dynamic> userData, String token) async {
    // Store access token securely
    await _secureStorage.write(key: 'auth_token', value: token);
    
    // Store user data
    await _secureStorage.write(
      key: 'user_data', 
      value: userData.toString()
    );
    
    setState(() {
      _currentUser = userData;
    });
  }
  
  // ADD: Method to logout
  Future<void> logout() async {
    await _secureStorage.delete(key: 'auth_token');
    await _secureStorage.delete(key: 'refresh_token');
    await _secureStorage.delete(key: 'user_data');
    
    setState(() {
      _currentUser = null;
    });
    
    // Navigate to landing page
    if (mounted) {
      Navigator.pushNamedAndRemoveUntil(
        context,
        '/',
        (route) => false,
      );
    }
  }

  // ADD: Method to clear auth state without navigation
  void clearAuthState() {
    setState(() {
      _currentUser = null;
      _initialRoute = '/';
    });
  }

  // Helper method to get user email
  Future<String> _getUserEmail() async {
    try {
      // Check secure storage for user data
      final userData = await _secureStorage.read(key: 'user_data');
      if (userData != null && userData.contains('"email":')) {
        // Parse email from stored data
        // This is simplified - in reality, parse JSON properly
        return 'user@example.com'; // Replace with actual parsing
      }
      return 'user@example.com';
    } catch (e) {
      print('Error getting user email: $e');
      return 'user@example.com';
    }
  }

  // Helper method to fetch property details from API
  Future<Map<String, dynamic>?> _fetchPropertyDetails(String propertyId) async {
    try {
      const apiUrl = 'https://houseriteapp-main-backend-production.up.railway.app/api/v1';
      final response = await http.get(
        Uri.parse('$apiUrl/properties/$propertyId'),
        headers: {
          'Content-Type': 'application/json',
        },
      ).timeout(const Duration(seconds: 10));

      if (response.statusCode == 200) {
        final property = jsonDecode(response.body);
        debugPrint('✅ Fetched property details for: $propertyId');
        return property;
      } else {
        debugPrint('❌ Failed to fetch property: ${response.statusCode}');
        return null;
      }
    } catch (e) {
      debugPrint('❌ Error fetching property details: $e');
      return null;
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
            navigatorKey: _navigatorKey,
            routes: {
              '/': (context) => const LandingPage(),
              '/login': (context) => LoginPage(
                onLoginSuccess: (userData, token) {
                  // Update auth state
                  final appState = context.findAncestorStateOfType<HouseriteAppState>();
                  if (appState != null) {
                    appState.updateAuthState(userData, token);
                  }
                },
              ),
              '/termsOfService': (context) => const TermsOfServiceScreen(),
              '/forgot-password': (context) => const ForgotPasswordPage(),
              '/enter-code': (context) {
                final args = ModalRoute.of(context)!.settings.arguments as Map<String, dynamic>;
                return EnterCodeScreen(email: args['email']);
              },
              // ADD reset-password route
              '/reset-password': (context) {
                final args = ModalRoute.of(context)!.settings.arguments as Map<String, dynamic>;
                return ResetPasswordScreen(email: args['email'], resetToken: args['resetToken'] ?? '');
              },
              '/privacyPolicy': (context) => const PrivacyPolicyScreen(),
              '/careers': (context) => CareersScreen(),
              '/careers2': (context) => InternshipScreen(),
              '/signup': (context) => SignupPage(
                // Pass callback for signup success
                //onSignupSuccess: () {
                  // Could auto-login or just show success
                //},
              ),
              '/home': (context) => HomePage(
                // Pass logout function
                //onLogout: logout,
                //userData: _currentUser,
              ),
              '/messages': (context) => const MessagesPage(),
              '/about': (context) => const AboutPage(),
              '/admin/dashboard': (context) => AdminDashboard(
                //onLogout: logout,
                //userData: _currentUser,
              ),
              '/admin/conversations': (context) => const AdminConversationsPage(),
              '/admin/users': (context) => const AdminUsersPage(),
              '/admin/properties': (context) => const AdminPropertiesPage(),
              '/admin/analytics': (context) => const AdminAnalyticsPage(),
              '/admin/settings': (context) => const AdminSettingsPage(),
              '/admin/careers': (context) => const AdminCareersManagement(),
              '/admin/content': (context) => const AdminContentManagementPage(),
              '/admin/blog': (context) => const AdminBlogManagementPage(),
              '/admin/feedback': (context) => const AdminFeedbackPage(),
            },
            onGenerateRoute: (settings) {
              // Handle deep link route: /property/{propertyId}
              if (settings.name != null && settings.name!.startsWith('/property/')) {
                final propertyId = settings.name!.replaceFirst('/property/', '');
                debugPrint('🔗 Handling deep link route for property: $propertyId');
                
                return MaterialPageRoute(
                  builder: (context) => FutureBuilder<Map<String, dynamic>?>(
                    future: _fetchPropertyDetails(propertyId),
                    builder: (context, snapshot) {
                      if (snapshot.connectionState == ConnectionState.waiting) {
                        return Scaffold(
                          appBar: AppBar(title: const Text('Loading Property...')),
                          body: const Center(child: CircularProgressIndicator()),
                        );
                      }
                      
                      if (snapshot.hasError || snapshot.data == null) {
                        return Scaffold(
                          appBar: AppBar(title: const Text('Property Not Found')),
                          body: Center(
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                const Icon(Icons.error_outline, size: 48, color: Colors.grey),
                                const SizedBox(height: 16),
                                const Text('Could not load property details'),
                                const SizedBox(height: 16),
                                ElevatedButton(
                                  onPressed: () => Navigator.pop(context),
                                  child: const Text('Go Back'),
                                ),
                              ],
                            ),
                          ),
                        );
                      }
                      
                      final property = snapshot.data!;
                      return ApartmentDetailPage(
                        imageUrls: List<String>.from(property['image_urls'] ?? []),
                        price: (property['total_price'] ?? property['price']).toString(),
                        basePrice: (property['price']).toString(),
                        houseriteCharges: (property['houserite_charges'] ?? 0).toString(),
                        description: property['description'] ?? 'No description',
                        location: property['location'] ?? 'Unknown',
                        title: property['title'] ?? 'Property',
                        propertyId: property['id'] ?? propertyId,
                        amenities: List<String>.from(property['amenities'] ?? []),
                        size: (property['size'] ?? 0).toDouble(),
                        bedrooms: property['bedrooms'] ?? 0,
                        bathrooms: property['bathrooms'] ?? 0,
                        propertyType: property['listing_type'] ?? 'Property',
                        viewsCount: property['views_count'] ?? 0,
                      );
                    },
                  ),
                );
              }
              if (settings.name == '/apartmentDetail') {
                final args = settings.arguments as Map<String, dynamic>;
                final videoUrl = args['videoUrl'];
                debugPrint('🎬 Route builder received videoUrl: $videoUrl');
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
                    videoUrl: videoUrl,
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