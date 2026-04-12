import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:houseriteapp/profilePage.dart';
import 'package:houseriteapp/MessagesPage.dart';
import 'package:houseriteapp/menuPage.dart';
import 'package:houseriteapp/savedPage.dart';
import 'dart:async';
import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:provider/provider.dart';
import 'package:houseriteapp/ThemeProvider.dart';
import 'package:houseriteapp/Service/api_service.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:houseriteapp/main.dart';
import 'package:houseriteapp/mylistings.dart';

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> with WidgetsBindingObserver {
  String _userFirstName = '';
  int _unreadMessageCount = 0;
  StreamSubscription<List<Map<String, dynamic>>>? _messageSubscription;
  final _secureStorage = const FlutterSecureStorage();
  bool _isShowingOnboarding = false;
  Timer? _messagePollingTimer;

  // Track viewed properties to avoid duplicate increments
  final Set<String> _viewedProperties = {};

  // final supabase = Supabase.instance.client; // TODO: Migrate to FastAPI

  int _currentIndex = 0;
  bool _showMenu = false;
  bool _isAdmin = false;
  bool _loadingUser = true;

  // Pagination variables
  int _currentPage = 1;
  int _itemsPerPage = 6; // Properties per page
  late List<Map<String, dynamic>> _allProperties = [];

  // Filter properties
  final Map<String, dynamic> _filters = {
    'searchQuery': '',
    'minPrice': null,
    'maxPrice': null,
    'listingType': null,
    'location': '',
  };

  final Map<String, bool> _favorites = {};

  // Debounce timer for search
  Timer? _searchDebounceTimer;

  // Refresh control
  bool _isRefreshing = false;
  final GlobalKey<RefreshIndicatorState> _refreshIndicatorKey = GlobalKey<RefreshIndicatorState>();
  
  // Properties future cache to prevent infinite rebuilds
  Future<List<Map<String, dynamic>>>? _filteredPropertiesFuture;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _filteredPropertiesFuture = _getFilteredProperties();
    _loadUserData();
    _setupMessageListener();
    _setupRealtimeSubscription();
    // Start polling to refresh message count every 5 seconds
    _startMessagePolling();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _maybeShowFirstLoginOnboarding();
    });
  }

  void _startMessagePolling() {
    _messagePollingTimer = Timer.periodic(const Duration(seconds: 5), (_) {
      _refreshUnreadMessageCount();
    });
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _messagePollingTimer?.cancel();
    _messageSubscription?.cancel();
    _searchDebounceTimer?.cancel();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    // Refresh unread message count when app returns to focus
    if (state == AppLifecycleState.resumed) {
      _refreshUnreadMessageCount();
    }
  }

  void _setupRealtimeSubscription() {
    // TODO: Migrate to FastAPI
    // final user = supabase.auth.currentUser;
    // if (user == null) return;

    // supabase.channel('conversations')
    //     .onPostgresChanges(
    //   event: PostgresChangeEvent.all,
    //   schema: 'public',
    //   table: 'conversations',
    //   filter: PostgresChangeFilter(
    //     type: PostgresChangeFilterType.eq,
    //     column: 'user_id',
    //     value: user.id,
    //   ),
    //   callback: (payload) {
    //     _refreshMessageCount();
    //   },
    // )
    //     .subscribe();
  }

  void _setupMessageListener() {
    // Load message count immediately when home page opens
    _refreshUnreadMessageCount();
  }

  Future<void> _refreshUnreadMessageCount() async {
    try {
      final token = await _secureStorage.read(key: 'auth_token');
      if (token == null) return;

      final response = await http.get(
        Uri.parse('https://houseriteapp-main-backend-production.up.railway.app/api/v1/conversations'),
        headers: {
          'Authorization': 'Bearer $token',
          'Content-Type': 'application/json',
        },
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body) as List;
        final conversations = data.cast<Map<String, dynamic>>();
        
        int unreadCount = 0;
        for (var conversation in conversations) {
          final count = conversation['unread_count'] ?? 0;
          unreadCount += count as int;
        }

        if (mounted) {
          setState(() {
            _unreadMessageCount = unreadCount;
          });
        }
      }
    } catch (e) {
      debugPrint('Error refreshing unread message count: $e');
    }
  }

  // Method to increment view count for a property
  Future<void> _incrementPropertyViews(String propertyId) async {
    try {
      // Check if user has already viewed this property in this session
      if (_viewedProperties.contains(propertyId)) {
        return;
      }

      // TODO: Migrate to FastAPI
      // Increment the view count in Supabase
      // await supabase.rpc('increment_property_views', params: {'property_id': propertyId});

      // Add to viewed properties set
      _viewedProperties.add(propertyId);
    } catch (e) {
      debugPrint('Error incrementing view count: $e');
    }
  }

  void _refreshMessageCount() {
    // TODO: Migrate to FastAPI
    // final user = supabase.auth.currentUser;
    // if (user == null) return;
    _setupMessageListener();
  }

  // Add this refresh method
  Future<void> _refreshData() async {
    setState(() {
      _isRefreshing = true;
    });

    try {
      // Clear all filters first
      _clearFilters();

      // Reload user data
      await _loadUserData();

      // Refresh message count
      _refreshMessageCount();

      // Clear viewed properties to allow recounting
      _viewedProperties.clear();

      // The properties stream will automatically update
      // You can add any other data that needs refreshing here

      // Simulate a slight delay for better UX
      await Future.delayed(const Duration(milliseconds: 500));
    } catch (e) {
      debugPrint('Error refreshing data: $e');
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Error refreshing data: $e'),
          backgroundColor: Colors.red,
        ),
      );
    } finally {
      if (mounted) {
        setState(() {
          _isRefreshing = false;
        });
      }
    }
  }

  // Manual refresh method for the button
  void _manualRefresh() {
    _refreshIndicatorKey.currentState?.show();
  }

  // Pagination methods
  List<Map<String, dynamic>> _getPaginatedProperties(List<Map<String, dynamic>> properties) {
    _allProperties = properties;
    final startIndex = (_currentPage - 1) * _itemsPerPage;
    final endIndex = startIndex + _itemsPerPage;
    
    if (startIndex >= properties.length) {
      return [];
    }
    
    return properties.sublist(startIndex, endIndex.clamp(0, properties.length));
  }

  int get _totalPages {
    return (_allProperties.length / _itemsPerPage).ceil();
  }

  void _goToPage(int page) {
    if (page >= 1 && page <= _totalPages) {
      setState(() {
        _currentPage = page;
      });
      // Scroll to top of properties list
      _scrollToTop();
    }
  }

  void _nextPage() {
    if (_currentPage < _totalPages) {
      _goToPage(_currentPage + 1);
    }
  }

  void _previousPage() {
    if (_currentPage > 1) {
      _goToPage(_currentPage - 1);
    }
  }

  void _scrollToTop() {
    // This will be handled by the ListView key if needed
  }

  Future<List<Map<String, dynamic>>> _getFilteredProperties() async {
    try {
      // Fetch all properties from FastAPI
      final properties = await ApiService.getProperties();

      // Apply filters in Dart (since backend filtering is not yet implemented)
      return _applyFilters(properties);
    } catch (e) {
      debugPrint('Error fetching properties: $e');
      return [];
    }
  }

  // Apply all active filters
  List<Map<String, dynamic>> _applyFilters(List<Map<String, dynamic>> properties) {
    List<Map<String, dynamic>> filtered = List.from(properties);

    // Search query filter
    if (_filters['searchQuery']!.isNotEmpty) {
      final query = _filters['searchQuery']!.toLowerCase();
      filtered = filtered.where((property) {
        final price = property['price']?.toString().toLowerCase() ?? '';
        final description = property['description']?.toString().toLowerCase() ?? '';
        final location = property['location']?.toString().toLowerCase() ?? '';
        final listingType = property['listing_type']?.toString().toLowerCase() ?? '';
        final title = property['title']?.toString().toLowerCase() ?? '';

        return price.contains(query) ||
            description.contains(query) ||
            location.contains(query) ||
            listingType.contains(query) ||
            title.contains(query);
      }).toList();
    }

    // Price range filter
    if (_filters['minPrice'] != null) {
      filtered = filtered.where((property) {
        final price = double.tryParse(property['price']?.toString() ?? '0') ?? 0;
        return price >= (_filters['minPrice'] as double);
      }).toList();
    }

    if (_filters['maxPrice'] != null) {
      filtered = filtered.where((property) {
        final price = double.tryParse(property['price']?.toString() ?? '0') ?? 0;
        return price <= (_filters['maxPrice'] as double);
      }).toList();
    }

    // Listing type filter
    if (_filters['listingType'] != null) {
      filtered = filtered.where((property) {
        return property['listing_type']?.toString().toLowerCase() ==
            _filters['listingType']!.toString().toLowerCase();
      }).toList();
    }

    // Location filter
    if (_filters['location']!.isNotEmpty) {
      filtered = filtered.where((property) {
        final location = property['location']?.toString().toLowerCase() ?? '';
        return location.contains(_filters['location']!.toLowerCase());
      }).toList();
    }

    return filtered;
  }

  // Clear all filters
  void _clearFilters() {
    setState(() {
      _filters['searchQuery'] = '';
      _filters['minPrice'] = null;
      _filters['maxPrice'] = null;
      _filters['listingType'] = null;
      _filters['location'] = '';
      _updateFiltersAndProperties();
    });
  }

  // Check if any filters are active
  bool get _hasActiveFilters {
    return _filters['searchQuery']!.isNotEmpty ||
        _filters['minPrice'] != null ||
        _filters['maxPrice'] != null ||
        _filters['listingType'] != null ||
        _filters['location']!.isNotEmpty;
  }

  // Debounced search method
  void _updateFiltersAndProperties() {
    // Reset to first page when filters change
    _currentPage = 1;
    _filteredPropertiesFuture = _getFilteredProperties();
  }

  void _onSearchChanged(String value) {
    // Cancel previous timer if it exists
    _searchDebounceTimer?.cancel();

    // Start a new timer that will trigger after 2 seconds of inactivity
    _searchDebounceTimer = Timer(const Duration(seconds: 2), () {
      if (mounted) {
        setState(() {
          _filters['searchQuery'] = value;
          _updateFiltersAndProperties();
        });
      }
    });
  }

  Future<void> _loadUserData() async {
    try {
      final token = await const FlutterSecureStorage().read(key: 'auth_token');
      
      if (token == null || token.isEmpty) {
        setState(() => _loadingUser = false);
        return;
      }

      final userData = await ApiService.getCurrentUser(token: token);
      
      setState(() {
        _isAdmin = userData['is_admin'] ?? false;
        _userFirstName = userData['first_name'] ?? '';
        _loadingUser = false;
      });
    } catch (e) {
      debugPrint('Error loading user data: $e');
      setState(() {
        _isAdmin = false;
        _userFirstName = '';
        _loadingUser = false;
      });
    }
  }

  String? _extractUserIdFromToken(String token) {
    try {
      final parts = token.split('.');
      if (parts.length != 3) return null;

      String payload = parts[1].replaceAll('-', '+').replaceAll('_', '/');
      while (payload.length % 4 != 0) {
        payload += '=';
      }

      final decoded = utf8.decode(base64Decode(payload));
      final Map<String, dynamic> payloadMap = jsonDecode(decoded) as Map<String, dynamic>;
      final userId = payloadMap['sub'];
      return userId?.toString();
    } catch (e) {
      debugPrint('Could not decode token payload for onboarding: $e');
      return null;
    }
  }

  Future<void> _maybeShowFirstLoginOnboarding() async {
    if (!mounted || _isShowingOnboarding) return;

    try {
      final token = await _secureStorage.read(key: 'auth_token');
      if (token == null || token.isEmpty) return;

      final userId = _extractUserIdFromToken(token);
      if (userId == null || userId.isEmpty) return;

      final onboardingKey = 'onboarding_seen_$userId';
      final hasSeenOnboarding = await _secureStorage.read(key: onboardingKey);

      if (hasSeenOnboarding == 'true' || !mounted) {
        return;
      }

      _isShowingOnboarding = true;
      await Future.delayed(const Duration(milliseconds: 250));
      if (!mounted) return;

      await _showOnboardingTour();
      await _secureStorage.write(key: onboardingKey, value: 'true');
    } catch (e) {
      debugPrint('Error checking onboarding state: $e');
    } finally {
      _isShowingOnboarding = false;
    }
  }

  Future<void> _showOnboardingTour() async {
    if (!mounted) return;

    // Each step: icon, title, description, optional actionLabel + actionCallback
    final List<Map<String, dynamic>> steps = [
      {
        'icon': Icons.home_work_rounded,
        'title': 'Welcome to Houserite 🏠',
        'description':
            'Your one-stop platform for finding and listing verified properties across Nigeria. Let\'s quickly show you around.',
        'actionLabel': null,
      },
      {
        'icon': Icons.search_rounded,
        'title': 'Search & Filter',
        'description':
            'Use the search bar and filters (price, type, location) right on the home screen to find what you\'re looking for in seconds.',
        'actionLabel': 'Try it now →',
        'actionIsClose': true, // just close — search bar is already on the home screen
      },
      {
        'icon': Icons.bookmark_rounded,
        'title': 'Save Properties',
        'description':
            'Tap the bookmark icon on any listing to save it. Access all your saved properties from the Saved tab at the bottom.',
        'actionLabel': 'View Saved →',
        'actionIsClose': false,
        'actionPage': 'saved',
      },
      {
        'icon': Icons.add_home_work_rounded,
        'title': 'List Your Property',
        'description':
            'Have a property to rent or sell? Submit your listing from My Listings — our team reviews and publishes it for you.',
        'actionLabel': 'Submit a Listing →',
        'actionIsClose': false,
        'actionPage': 'mylistings',
      },
      {
        'icon': Icons.message_rounded,
        'title': 'Chat & Inquire',
        'description':
            'Open any property and tap "Message" to chat directly with the listing owner about pricing, availability, or visits.',
        'actionLabel': 'Open Messages →',
        'actionIsClose': false,
        'actionPage': 'messages',
      },
    ];

    final pageController = PageController();
    int currentPage = 0;

    // Capture the outer context before entering the dialog
    final outerContext = context;

    await showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (ctx, setDialogState) {
            final bool isLastPage = currentPage == steps.length - 1;
            final step = steps[currentPage];
            final String? actionLabel = step['actionLabel'] as String?;

            void doAction() {
              Navigator.of(dialogContext).pop();
              final page = step['actionPage'] as String?;
              if (page == null) return;
              if (page == 'saved') {
                Navigator.push(
                  outerContext,
                  MaterialPageRoute(builder: (_) => SavedPage(favorites: _favorites)),
                );
              } else if (page == 'mylistings') {
                Navigator.push(
                  outerContext,
                  MaterialPageRoute(builder: (_) => const MyListingsPage()),
                );
              } else if (page == 'messages') {
                Navigator.push(
                  outerContext,
                  MaterialPageRoute(builder: (_) => const MessagesPage()),
                );
              }
            }

            return Dialog(
              insetPadding: const EdgeInsets.symmetric(horizontal: 24, vertical: 40),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(24, 20, 24, 20),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    // Skip row
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          '${currentPage + 1} / ${steps.length}',
                          style: TextStyle(color: Colors.grey[500], fontSize: 13),
                        ),
                        TextButton(
                          onPressed: () => Navigator.of(dialogContext).pop(),
                          child: const Text('Skip'),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),

                    // PageView content
                    SizedBox(
                      height: 240,
                      child: PageView.builder(
                        controller: pageController,
                        physics: const NeverScrollableScrollPhysics(),
                        itemCount: steps.length,
                        onPageChanged: (index) => setDialogState(() => currentPage = index),
                        itemBuilder: (_, index) {
                          final item = steps[index];
                          return Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              CircleAvatar(
                                radius: 36,
                                backgroundColor: Colors.blue.withValues(alpha: 0.1),
                                child: Icon(
                                  item['icon'] as IconData,
                                  color: Colors.blue,
                                  size: 38,
                                ),
                              ),
                              const SizedBox(height: 18),
                              Text(
                                item['title'] as String,
                                style: const TextStyle(
                                  fontSize: 19,
                                  fontWeight: FontWeight.bold,
                                ),
                                textAlign: TextAlign.center,
                              ),
                              const SizedBox(height: 10),
                              Text(
                                item['description'] as String,
                                style: TextStyle(fontSize: 14, color: Colors.grey[700], height: 1.45),
                                textAlign: TextAlign.center,
                              ),
                            ],
                          );
                        },
                      ),
                    ),

                    const SizedBox(height: 16),

                    // Dot indicators
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: List.generate(
                        steps.length,
                        (index) => AnimatedContainer(
                          duration: const Duration(milliseconds: 200),
                          margin: const EdgeInsets.symmetric(horizontal: 4),
                          height: 8,
                          width: currentPage == index ? 20 : 8,
                          decoration: BoxDecoration(
                            color: currentPage == index ? Colors.blue : Colors.grey.shade300,
                            borderRadius: BorderRadius.circular(10),
                          ),
                        ),
                      ),
                    ),

                    const SizedBox(height: 20),

                    // Action button (takes user to the real feature)
                    if (actionLabel != null)
                      SizedBox(
                        width: double.infinity,
                        child: ElevatedButton(
                          onPressed: () {
                            if (step['actionIsClose'] == true) {
                              Navigator.of(dialogContext).pop();
                            } else {
                              doAction();
                            }
                          },
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.blue,
                            foregroundColor: Colors.white,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                            padding: const EdgeInsets.symmetric(vertical: 14),
                          ),
                          child: Text(actionLabel, style: const TextStyle(fontSize: 15)),
                        ),
                      ),

                    if (actionLabel != null) const SizedBox(height: 8),

                    // Back / Next row
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        TextButton(
                          onPressed: currentPage == 0
                              ? null
                              : () {
                                  pageController.previousPage(
                                    duration: const Duration(milliseconds: 220),
                                    curve: Curves.easeInOut,
                                  );
                                },
                          child: const Text('Back'),
                        ),
                        ElevatedButton(
                          onPressed: () {
                            if (isLastPage) {
                              Navigator.of(dialogContext).pop();
                            } else {
                              pageController.nextPage(
                                duration: const Duration(milliseconds: 220),
                                curve: Curves.easeInOut,
                              );
                            }
                          },
                          style: ElevatedButton.styleFrom(
                            backgroundColor: isLastPage ? Colors.green : Colors.blue,
                            foregroundColor: Colors.white,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(10),
                            ),
                          ),
                          child: Text(isLastPage ? '🎉 Get Started' : 'Next →'),
                        ),
                      ],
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

  Future<void> _showLogoutDialog() async {
    final result = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Logout Options'),
        content: _isAdmin
            ? const Text('Do you want to logout or switch to admin view?')
            : const Text('Are you sure you want to logout?'),
        actions: _isAdmin
            ? [
          TextButton(
            onPressed: () => Navigator.pop(context, 'admin'),
            child: const Text('Switch to Admin'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, 'logout'),
            child: const Text('LOGOUT', style: TextStyle(color: Colors.red)),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
        ]
            : [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, 'logout'),
            child: const Text('LOGOUT', style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );

    if (result == 'logout') {
      try {
        const _secureStorage = FlutterSecureStorage();
        await _secureStorage.delete(key: 'auth_token');
        await _secureStorage.delete(key: 'user_data');
        
        debugPrint('✅ Secure storage cleared');
        
        // Clear all cached state data
        setState(() {
          _userFirstName = '';
          _unreadMessageCount = 0;
          _viewedProperties.clear();
          _loadingUser = true;
          _filters['searchQuery'] = '';
          _filters['minPrice'] = null;
          _filters['maxPrice'] = null;
          _filters['listingType'] = null;
          _filters['location'] = '';
          _favorites.clear();
          _isAdmin = false;
        });
        
        debugPrint('✅ State data cleared');
        
        // Use a small delay to ensure deletion completes
        await Future.delayed(const Duration(milliseconds: 500));
        
        // Navigate to landing page with proper context check
        if (!mounted) return;

        // Clear app-level auth state so login page doesn't auto-redirect
        final appState = context.findAncestorStateOfType<HouseriteAppState>();
        appState?.clearAuthState();
        
        Navigator.of(context).pushNamedAndRemoveUntil(
          '/',
          (route) => false,
        );
        
        debugPrint('✅ Navigated to landing page');
      } catch (e) {
        debugPrint('❌ Logout error: $e');
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Logout error: $e')),
        );
      }
    } else if (result == 'admin' && _isAdmin) {
      Navigator.of(context).pushNamedAndRemoveUntil('/admin/dashboard', (route) => false);
    }
  }

  Future<bool> _handleBackButton() async {
    if (_isAdmin) {
      final result = await showDialog<String>(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('Navigation Options'),
          content: const Text('Do you want to switch to admin dashboard or logout?'),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, 'admin'),
              child: const Text('Admin Dashboard'),
            ),
            TextButton(
              onPressed: () => Navigator.pop(context, 'logout'),
              child: const Text('LOGOUT', style: TextStyle(color: Colors.red)),
            ),
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancel'),
            ),
          ],
        ),
      );

      if (result == 'logout') {
        try {
          const _secureStorage = FlutterSecureStorage();
          await _secureStorage.delete(key: 'auth_token');
          await _secureStorage.delete(key: 'user_data');
          
          debugPrint('✅ Secure storage cleared');
          
          // Clear all cached state data
          setState(() {
            _userFirstName = '';
            _unreadMessageCount = 0;
            _viewedProperties.clear();
            _loadingUser = true;
            _filters['searchQuery'] = '';
            _filters['minPrice'] = null;
            _filters['maxPrice'] = null;
            _filters['listingType'] = null;
            _filters['location'] = '';
            _favorites.clear();
            _isAdmin = false;
          });
          
          debugPrint('✅ State data cleared');
          await Future.delayed(const Duration(milliseconds: 500));
          
          if (!mounted) return true;

          // Clear app-level auth state so login page doesn't auto-redirect
          final appState = context.findAncestorStateOfType<HouseriteAppState>();
          appState?.clearAuthState();
          
          Navigator.of(context).pushNamedAndRemoveUntil(
            '/',
            (route) => false,
          );
          
          debugPrint('✅ Navigated to landing page');
          return true;
        } catch (e) {
          debugPrint('❌ Logout error: $e');
          return true;
        }
      } else if (result == 'admin') {
        Navigator.of(context).pushNamedAndRemoveUntil('/admin/dashboard', (route) => false);
        return false;
      }
      return false;
    } else {
      final shouldLogout = await showDialog(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('Logout'),
          content: const Text('Are you sure you want to logout?'),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Stay Logged in'),
            ),
            TextButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('LOGOUT', style: TextStyle(color: Colors.red)),
            ),
          ],
        ),
      );

      if (shouldLogout == true) {
        try {
          const _secureStorage = FlutterSecureStorage();
          await _secureStorage.delete(key: 'auth_token');
          await _secureStorage.delete(key: 'user_data');
          
          debugPrint('✅ Secure storage cleared');
          
          // Clear all cached state data
          setState(() {
            _userFirstName = '';
            _unreadMessageCount = 0;
            _viewedProperties.clear();
            _loadingUser = true;
            _filters['searchQuery'] = '';
            _filters['minPrice'] = null;
            _filters['maxPrice'] = null;
            _filters['listingType'] = null;
            _filters['location'] = '';
            _favorites.clear();
            _isAdmin = false;
          });
          
          debugPrint('✅ State data cleared');
          await Future.delayed(const Duration(milliseconds: 500));
          
          if (!mounted) return true;

          // Clear app-level auth state so login page doesn't auto-redirect
          final appState = context.findAncestorStateOfType<HouseriteAppState>();
          appState?.clearAuthState();
          
          Navigator.of(context).pushNamedAndRemoveUntil(
            '/',
            (route) => false,
          );
          
          debugPrint('✅ Navigated to landing page');
          return true;
        } catch (e) {
          debugPrint('❌ Logout error: $e');
          return true;
        }
      }
      return false;
    }
  }

  void _handlePropertyFilter(String filterType) {
    setState(() {
      _filters['listingType'] = filterType;
    });
  }

  @override
  Widget build(BuildContext context) {
    final themeProvider = Provider.of<ThemeProvider>(context, listen: false);
    final theme = Theme.of(context);

    return WillPopScope(
      onWillPop: () async {
        if (_showMenu) {
          setState(() => _showMenu = false);
          return false;
        }
        return _handleBackButton();
      },
      child: Scaffold(
        backgroundColor: theme.colorScheme.surface,
        appBar: AppBar(
          elevation: 0,
          backgroundColor: theme.appBarTheme.backgroundColor,
          title: Row(
            children: [
              Image.asset(
                'assets/logo.jpg',
                width: 30,
                height: 30,
                errorBuilder: (context, error, stackTrace) =>
                    Icon(Icons.home, color: theme.colorScheme.primary),
              ),
              const SizedBox(width: 8),
              Text(
                'Houserite',
                style: TextStyle(
                  color: theme.colorScheme.onSurface,
                  fontWeight: FontWeight.bold,
                ),
              ),
              if (_isAdmin)
                Padding(
                  padding: const EdgeInsets.only(left: 8.0),
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(
                      color: Colors.blue,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Text(
                      'Admin',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 12,
                      ),
                    ),
                  ),
                ),
            ],
          ),
          actions: [
            // Refresh Button
            IconButton(
              icon: Stack(
                children: [
                  Icon(
                    Icons.refresh,
                    color: theme.colorScheme.onSurface,
                  ),
                  if (_isRefreshing)
                    Positioned(
                      right: 0,
                      top: 0,
                      child: Container(
                        padding: const EdgeInsets.all(2),
                        decoration: BoxDecoration(
                          color: Colors.red,
                          borderRadius: BorderRadius.circular(6),
                        ),
                        constraints: const BoxConstraints(minWidth: 8, minHeight: 8),
                      ),
                    ),
                ],
              ),
              onPressed: _isRefreshing ? null : _manualRefresh,
            ),
            IconButton(
              icon: Icon(Icons.logout, color: theme.colorScheme.onSurface),
              onPressed: _showLogoutDialog,
            ),
            IconButton(
              icon: Icon(Icons.menu, color: theme.colorScheme.onSurface),
              onPressed: () => setState(() => _showMenu = true),
            ),
          ],
        ),
        body: Stack(
          children: [
            RefreshIndicator(
              key: _refreshIndicatorKey,
              onRefresh: _refreshData,
              color: theme.colorScheme.primary,
              backgroundColor: theme.cardColor,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16.0),
                child: FutureBuilder<List<Map<String, dynamic>>>(
                  future: _filteredPropertiesFuture ?? _getFilteredProperties(),
                  builder: (context, snapshot) {
                    if (snapshot.hasError) {
                      return Center(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(Icons.error_outline, color: theme.colorScheme.error, size: 48),
                            const SizedBox(height: 16),
                            Text(
                              'Error loading properties',
                              style: TextStyle(fontSize: 18, color: theme.colorScheme.onSurface),
                            ),
                            const SizedBox(height: 8),
                            Text(
                              snapshot.error.toString(),
                              style: TextStyle(color: theme.colorScheme.onSurface.withOpacity(0.7)),
                            ),
                            const SizedBox(height: 16),
                            ElevatedButton.icon(
                              icon: Icon(Icons.refresh, color: theme.colorScheme.onPrimary),
                              label: Text('Try Again', style: TextStyle(color: theme.colorScheme.onPrimary)),
                              onPressed: _manualRefresh,
                              style: ElevatedButton.styleFrom(
                                backgroundColor: theme.colorScheme.primary,
                              ),
                            ),
                          ],
                        ),
                      );
                    }

                    if (!snapshot.hasData || snapshot.data!.isEmpty) {
                      return Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(Icons.search_off, color: theme.colorScheme.onSurface.withOpacity(0.5), size: 64),
                          const SizedBox(height: 16),
                          Text(
                            'No properties found',
                            style: TextStyle(fontSize: 18, color: theme.colorScheme.onSurface),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            'Try adjusting your filters or check back later',
                            style: TextStyle(color: theme.colorScheme.onSurface.withOpacity(0.7)),
                            textAlign: TextAlign.center,
                          ),
                          const SizedBox(height: 16),
                          ElevatedButton.icon(
                            icon: Icon(Icons.refresh, color: theme.colorScheme.onPrimary),
                            label: Text('Refresh', style: TextStyle(color: theme.colorScheme.onPrimary)),
                            onPressed: _manualRefresh,
                            style: ElevatedButton.styleFrom(
                              backgroundColor: theme.colorScheme.primary,
                            ),
                          ),
                        ],
                      );
                    }

                    if (snapshot.connectionState == ConnectionState.waiting && !_isRefreshing) {
                      return Center(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            CircularProgressIndicator(color: theme.colorScheme.primary),
                            const SizedBox(height: 16),
                            Text(
                              'Loading properties...',
                              style: TextStyle(color: theme.colorScheme.onSurface),
                            ),
                          ],
                        ),
                      );
                    }

                    final properties = snapshot.data ?? [];
                    
                    // Apply pagination
                    final paginatedProperties = _getPaginatedProperties(properties);

                    return ListView(
                      children: [
                        // Search and Filter Section
                        _buildSearchFilterSection(theme),
                        const SizedBox(height: 16),

                        // Active filters indicator
                        if (_hasActiveFilters) _buildActiveFiltersSection(theme),

                        if (!_loadingUser)
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                _userFirstName.isNotEmpty ? 'Welcome, $_userFirstName! 👋' : 'Welcome! 👋',
                                style: TextStyle(
                                  fontSize: 20,
                                  fontWeight: FontWeight.bold,
                                  color: theme.colorScheme.onSurface,
                                ),
                              ),
                              const SizedBox(height: 8),
                              Text(
                                'Find your dream home today',
                                style: TextStyle(
                                  fontSize: 16,
                                  color: theme.colorScheme.onSurface,
                                ),
                              ),
                            ],
                          ),
                        const SizedBox(height: 24),
                        Row(
                          children: [
                            Text(
                              'Featured Listings',
                              style: TextStyle(
                                fontSize: 20,
                                fontWeight: FontWeight.bold,
                                color: theme.colorScheme.onSurface,
                              ),
                            ),
                            const Spacer(),
                            if (_isRefreshing)
                              Row(
                                children: [
                                  SizedBox(
                                    width: 16,
                                    height: 16,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                      color: theme.colorScheme.primary,
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  Text(
                                    'Refreshing...',
                                    style: TextStyle(
                                      fontSize: 12,
                                      color: theme.colorScheme.onSurface.withOpacity(0.7),
                                    ),
                                  ),
                                ],
                              ),
                          ],
                        ),
                        const SizedBox(height: 16),
                        // Show total results
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 16.0),
                          child: Text(
                            'Showing ${((_currentPage - 1) * _itemsPerPage) + 1}-${((_currentPage - 1) * _itemsPerPage) + paginatedProperties.length} of ${properties.length} properties',
                            style: TextStyle(
                              fontSize: 12,
                              color: theme.colorScheme.onSurface.withOpacity(0.7),
                            ),
                          ),
                        ),
                        const SizedBox(height: 12),
                        if (paginatedProperties.isEmpty)
                          Padding(
                            padding: EdgeInsets.all(16.0),
                            child: Text(
                              'No properties found matching your filters',
                              style: TextStyle(fontSize: 16, color: theme.colorScheme.onSurface),
                            ),
                          )
                        else
                          ..._buildPropertyListings(paginatedProperties, theme),
                        
                        const SizedBox(height: 24),
                        
                        // Pagination controls
                        if (properties.isNotEmpty)
                          _buildPaginationControls(theme),
                        
                        const SizedBox(height: 32),
                      ],
                    );
                  },
                ),
              ),
            ),
            if (_showMenu)
              GestureDetector(
                onTap: () => setState(() => _showMenu = false),
                child: Container(color: Colors.black.withOpacity(0.4)),
              ),
            if (_showMenu)
              Positioned(
                right: 0,
                top: 0,
                bottom: 0,
                child: GestureDetector(
                  onTap: () {},
                  child: MenuDrawer(
                    onClose: () => setState(() => _showMenu = false),
                    onFilterProperties: _handlePropertyFilter,
                    scaffoldContext: context,
                  ),
                ),
              ),
          ],
        ),
        bottomNavigationBar: BottomNavigationBar(
          currentIndex: _currentIndex,
          selectedItemColor: theme.colorScheme.primary,
          unselectedItemColor: theme.colorScheme.onSurface.withOpacity(0.6),
          backgroundColor: theme.appBarTheme.backgroundColor,
          showSelectedLabels: true,
          showUnselectedLabels: true,
          type: BottomNavigationBarType.fixed,
          onTap: (index) {
            setState(() {
              _currentIndex = index;
              _showMenu = false;
            });

            if (index == 1) {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => SavedPage(favorites: _favorites),
                ),
              );
            } else if (index == 2) {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (context) => const MessagesPage()),
              ).then((_) {
                // Refresh unread message count when returning from MessagesPage
                _refreshUnreadMessageCount();
              });
            } else if (index == 3) {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (context) => const ProfilePage()),
              );
            }
          },
          items: [
            const BottomNavigationBarItem(
              icon: Icon(Icons.home),
              label: 'Home',
            ),
            BottomNavigationBarItem(
              icon: Stack(
                children: [
                  const Icon(Icons.bookmark),
                  if (_favorites.values.any((fav) => fav))
                    Positioned(
                      right: 0,
                      child: Container(
                        padding: const EdgeInsets.all(2),
                        decoration: BoxDecoration(
                          color: Colors.red,
                          borderRadius: BorderRadius.circular(6),
                        ),
                        constraints: const BoxConstraints(minWidth: 12, minHeight: 12),
                        child: Text(
                          '${_favorites.values.where((fav) => fav).length}',
                          style: const TextStyle(color: Colors.white, fontSize: 8),
                          textAlign: TextAlign.center,
                        ),
                      ),
                    ),
                ],
              ),
              label: 'Saved',
            ),
            BottomNavigationBarItem(
              icon: Stack(
                children: [
                  const Icon(Icons.message),
                  if (_unreadMessageCount > 0)
                    Positioned(
                      right: 0,
                      child: Container(
                        padding: const EdgeInsets.all(2),
                        decoration: BoxDecoration(
                          color: Colors.red,
                          borderRadius: BorderRadius.circular(6),
                        ),
                        constraints: const BoxConstraints(minWidth: 16, minHeight: 16),
                        child: Text(
                          '$_unreadMessageCount',
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 10,
                            fontWeight: FontWeight.bold,
                          ),
                          textAlign: TextAlign.center,
                        ),
                      ),
                    ),
                ],
              ),
              label: 'Messages',
            ),
            BottomNavigationBarItem(
              icon: Icon(Icons.person),
              label: 'Profile',
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSearchFilterSection(ThemeData theme) {
    return Column(
      children: [
        // Search Bar with debounce
        TextField(
          onChanged: _onSearchChanged, // Use the debounced method
          decoration: InputDecoration(
            hintText: 'Search properties...',
            prefixIcon: Icon(Icons.search, color: theme.colorScheme.onSurface.withOpacity(0.7)),
            filled: true,
            fillColor: theme.cardColor,
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide.none,
            ),
            contentPadding: const EdgeInsets.symmetric(vertical: 0),
            hintStyle: TextStyle(color: theme.colorScheme.onSurface.withOpacity(0.5)),
          ),
          style: TextStyle(color: theme.colorScheme.onSurface),
        ),
        const SizedBox(height: 12),

        // Filter Button
        Row(
          children: [
            Expanded(
              child: ElevatedButton.icon(
                icon: Icon(Icons.filter_list, color: theme.colorScheme.onPrimary),
                label: Text('Filters', style: TextStyle(color: theme.colorScheme.onPrimary)),
                onPressed: () => _showFilterDialog(theme),
                style: ElevatedButton.styleFrom(
                  backgroundColor: theme.colorScheme.primary,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  padding: const EdgeInsets.symmetric(vertical: 12),
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildActiveFiltersSection(ThemeData theme) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SizedBox(height: 16),
        Row(
          children: [
            Text(
              'Active Filters:',
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.bold,
                color: theme.colorScheme.onSurface,
              ),
            ),
            const Spacer(),
            GestureDetector(
              onTap: _clearFilters,
              child: Text(
                'Clear All',
                style: TextStyle(
                  fontSize: 14,
                  color: theme.colorScheme.primary,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: _buildActiveFilterChips(theme),
        ),
        const SizedBox(height: 16),
      ],
    );
  }

  List<Widget> _buildActiveFilterChips(ThemeData theme) {
    final chips = <Widget>[];

    if (_filters['searchQuery']!.isNotEmpty) {
      chips.add(
        Chip(
          label: Text('Search: ${_filters['searchQuery']}'),
          onDeleted: () {
            setState(() {
              _filters['searchQuery'] = '';
            });
          },
        ),
      );
    }

    if (_filters['listingType'] != null) {
      chips.add(
        Chip(
          label: Text('Type: ${_filters['listingType']}'),
          onDeleted: () {
            setState(() {
              _filters['listingType'] = null;
            });
          },
        ),
      );
    }

    if (_filters['minPrice'] != null) {
      chips.add(
        Chip(
          label: Text('Min: ₦${NumberFormat('#,##0').format(_filters['minPrice'])}'),
          onDeleted: () {
            setState(() {
              _filters['minPrice'] = null;
            });
          },
        ),
      );
    }

    if (_filters['maxPrice'] != null) {
      chips.add(
        Chip(
          label: Text('Max: ₦${NumberFormat('#,##0').format(_filters['maxPrice'])}'),
          onDeleted: () {
            setState(() {
              _filters['maxPrice'] = null;
            });
          },
        ),
      );
    }

    if (_filters['location']!.isNotEmpty) {
      chips.add(
        Chip(
          label: Text('Location: ${_filters['location']}'),
          onDeleted: () {
            setState(() {
              _filters['location'] = '';
            });
          },
        ),
      );
    }

    return chips;
  }

  void _showFilterDialog(ThemeData theme) {
    double? minPrice = _filters['minPrice'];
    double? maxPrice = _filters['maxPrice'];
    String? selectedListingType = _filters['listingType'];
    String location = _filters['location']!;

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Filter Properties', style: TextStyle(color: theme.colorScheme.onSurface)),
        backgroundColor: theme.cardColor,
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Price Range
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Price Range', style: TextStyle(
                    fontWeight: FontWeight.bold,
                    color: theme.colorScheme.onSurface,
                  )),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          decoration: InputDecoration(
                            labelText: 'Min Price',
                            hintText: '0',
                            border: OutlineInputBorder(),
                          ),
                          keyboardType: TextInputType.number,
                          onChanged: (value) {
                            minPrice = double.tryParse(value);
                          },
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: TextField(
                          decoration: InputDecoration(
                            labelText: 'Max Price',
                            hintText: '100000000',
                            border: OutlineInputBorder(),
                          ),
                          keyboardType: TextInputType.number,
                          onChanged: (value) {
                            maxPrice = double.tryParse(value);
                          },
                        ),
                      ),
                    ],
                  ),
                ],
              ),
              const SizedBox(height: 16),

              // Listing Type
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Listing Type', style: TextStyle(
                    fontWeight: FontWeight.bold,
                    color: theme.colorScheme.onSurface,
                  )),
                  const SizedBox(height: 8),
                  DropdownButtonFormField<String>(
                    initialValue: selectedListingType,
                    decoration: InputDecoration(
                      border: OutlineInputBorder(),
                      hintText: 'Select type',
                    ),
                    items: ['Sale', 'Rental', 'Lease', 'Pre Sale'].map((type) {
                      return DropdownMenuItem(
                        value: type,
                        child: Text(type),
                      );
                    }).toList(),
                    onChanged: (value) {
                      selectedListingType = value;
                    },
                  ),
                ],
              ),
              const SizedBox(height: 16),

              // Location
              TextField(
                decoration: InputDecoration(
                  labelText: 'Location',
                  hintText: 'Enter location...',
                  border: OutlineInputBorder(),
                ),
                onChanged: (value) {
                  location = value;
                },
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.pop(context);
            },
            child: Text('Cancel', style: TextStyle(color: theme.colorScheme.onSurface)),
          ),
          TextButton(
            onPressed: () {
              setState(() {
                _filters['minPrice'] = minPrice;
                _filters['maxPrice'] = maxPrice;
                _filters['listingType'] = selectedListingType;
                _filters['location'] = location;
              });
              Navigator.pop(context);
            },
            child: Text('Apply Filters', style: TextStyle(color: theme.colorScheme.primary)),
          ),
        ],
      ),
    );
  }

  List<Widget> _buildPropertyListings(List<Map<String, dynamic>> properties, ThemeData theme) {
    return properties.map((property) {
      final imageUrls = (property['image_urls'] as List<dynamic>?)
          ?.cast<String>()
          .map((url) => url.replaceAll(RegExp(r'\s+'), '')) // Remove ALL whitespace including newlines
          .where((url) => url.isNotEmpty) // Filter out empty strings
          .toList() ?? [];
      final imageUrl = imageUrls.isNotEmpty ? imageUrls[0] : 'assets/placeholder.jpg';
      final propertyId = property['id']?.toString() ?? '';
      final shortId = propertyId.length >= 4 ? propertyId.substring(0, 4).toUpperCase() : propertyId;

      // Get view count from property
      final viewsCount = property['views_count'] as int? ?? 0;

      // Get facilities from property
      final facilities = property['facilities'] as Map<String, dynamic>? ?? {};

      return Column(
        children: [
          _buildPropertyCard(
            property: property,
            imageUrl: imageUrl,
            title: property['title'] ?? '',
            description: property['description'] ?? '',
            location: property['location'] ?? '',
            listingType: property['listing_type'] ?? '',
            propertyId: propertyId,
            shortId: shortId,
            allImageUrls: imageUrls,
            viewsCount: viewsCount,
            facilities: facilities,
            theme: theme,
          ),
          const SizedBox(height: 12),
        ],
      );
    }).toList();
  }

  Widget _buildPropertyCard({
    required Map<String, dynamic> property,
    required String imageUrl,
    required String title,
    required String description,
    required String location,
    required String listingType,
    required String propertyId,
    required String shortId,
    required List<String> allImageUrls,
    required int viewsCount,
    required Map<String, dynamic> facilities,
    required ThemeData theme,
  }) {
    // Get the correct price with charges
    final totalPriceWithCharges = (property['total_price'] as num?)?.toDouble() ??
        (property['price'] as num?)?.toDouble() ?? 0;

    final basePrice = (property['price'] as num?)?.toDouble() ?? 0;
    final houseriteCharges = (property['houserite_charges'] as num?)?.toDouble() ?? 0;
    final serviceChargePercentage = (property['service_charge_percentage'] as num?)?.toDouble() ?? 0;

    String formattedPrice = '₦${NumberFormat('#,##0').format(totalPriceWithCharges)}';

    final typeColors = {
      'Sale': Colors.green,
      'Rental': Colors.blue,
      'Lease': Colors.orange,
      'Pre Sale': Colors.purple,
    };

    // Get available facilities icons BEFORE using them
    final availableFacilities = _getAvailableFacilities(facilities);

    // Increment view count when card is tapped
    void onCardTap() {
      // Increment view count
      _incrementPropertyViews(propertyId);

      // Navigate to detail page
      final videoUrl = property['video_url'];
      debugPrint('🎬 Navigation: videoUrl = $videoUrl for property $propertyId');
      Navigator.pushNamed(context, '/apartmentDetail', arguments: {
        'imageUrls': allImageUrls,
        'price': totalPriceWithCharges.toString(),
        'basePrice': basePrice.toString(),
        'houseriteCharges': houseriteCharges.toString(),
        'description': description,
        'title': title,
        'location': location,
        'propertyId': propertyId,
        'amenities': (property['amenities'] as List<dynamic>?)?.cast<String>() ?? [],
        'size': property['size'] ?? 0,
        'bedrooms': property['bedrooms'] ?? 0,
        'bathrooms': property['bathrooms'] ?? 0,
        'propertyType': property['listingType'] ?? 'Property',
        'viewsCount': viewsCount + 1,
        'videoUrl': videoUrl,
      });
    }

    return Card(
      elevation: 3,
      color: theme.cardColor,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: onCardTap,
        child: Stack(
          children: [
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                ClipRRect(
                  borderRadius: const BorderRadius.vertical(top: Radius.circular(12)),
                  child: Stack(
                    children: [
                      CachedNetworkImage(
                        imageUrl: imageUrl,
                        height: 180,
                        width: double.infinity,
                        fit: BoxFit.cover,
                        placeholder: (context, url) => Container(
                          color: theme.colorScheme.surface,
                          child: Center(
                            child: CircularProgressIndicator(color: theme.colorScheme.primary),
                          ),
                        ),
                        errorWidget: (context, url, error) => Container(
                          color: theme.colorScheme.surface,
                          child: Icon(Icons.error, size: 50, color: theme.colorScheme.error),
                        ),
                      ),
                      // Views overlay on image
                      Positioned(
                        bottom: 8,
                        left: 8,
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                          decoration: BoxDecoration(
                            color: Colors.black.withOpacity(0.7),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Row(
                            children: [
                              Icon(Icons.remove_red_eye, size: 14, color: Colors.white),
                              const SizedBox(width: 4),
                              Text(
                                _formatViewsCount(viewsCount),
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 12,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      // Facilities overlay on image
                      if (availableFacilities.isNotEmpty)
                        Positioned(
                          bottom: 8,
                          right: 8,
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                            decoration: BoxDecoration(
                              color: Colors.black.withOpacity(0.7),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Row(
                              children: [
                                Icon(Icons.emoji_food_beverage, size: 14, color: Colors.white),
                                const SizedBox(width: 4),
                                Text(
                                  '${availableFacilities.length} amenities',
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 12,
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.all(12.0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                formattedPrice,
                                style: TextStyle(
                                  fontSize: 18,
                                  fontWeight: FontWeight.bold,
                                  color: Colors.green.shade800,
                                ),
                              ),
                              if (houseriteCharges > 0)
                                Text(
                                  'Includes ₦${NumberFormat('#,##0').format(houseriteCharges)} service fee',
                                  style: TextStyle(
                                    fontSize: 10,
                                    color: Colors.grey.shade600,
                                    fontStyle: FontStyle.italic,
                                  ),
                                ),
                            ],
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                            decoration: BoxDecoration(
                              color: typeColors[listingType] ?? Colors.grey,
                              borderRadius: BorderRadius.circular(4),
                            ),
                            child: Text(
                              listingType,
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 12,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              title,
                              style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w600,
                                color: theme.colorScheme.onSurface,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          // Views count in text section
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                            decoration: BoxDecoration(
                              color: theme.colorScheme.surface.withOpacity(0.5),
                              borderRadius: BorderRadius.circular(4),
                            ),
                            child: Row(
                              children: [
                                Icon(Icons.remove_red_eye, size: 12, color: theme.colorScheme.onSurface),
                                const SizedBox(width: 2),
                                Text(
                                  _formatViewsCount(viewsCount),
                                  style: TextStyle(
                                    fontSize: 10,
                                    color: theme.colorScheme.onSurface,
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'ID: $shortId',
                        style: TextStyle(
                          fontSize: 12,
                          color: theme.colorScheme.onSurface.withOpacity(0.7),
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        location,
                        style: TextStyle(
                          fontSize: 13,
                          color: theme.colorScheme.onSurface.withOpacity(0.7),
                        ),
                      ),
                      // Facilities icons row - ADD THIS SECTION
                      if (availableFacilities.isNotEmpty)
                        Padding(
                          padding: const EdgeInsets.only(top: 8.0),
                          child: Wrap(
                            spacing: 8,
                            runSpacing: 4,
                            children: availableFacilities,
                          ),
                        ),
                    ],
                  ),
                ),
              ],
            ),
            Positioned(
              top: 8,
              right: 8,
              child: IconButton(
                icon: Icon(
                  _favorites[imageUrl] ?? false ? Icons.favorite : Icons.favorite_border,
                  color: _favorites[imageUrl] ?? false ? Colors.red : Colors.white,
                  size: 28,
                ),
                onPressed: () {
                  setState(() {
                    _favorites[imageUrl] = !(_favorites[imageUrl] ?? false);
                  });
                  ScaffoldMessenger.of(context).showSnackBar(SnackBar(
                    content: Text(_favorites[imageUrl] ?? false ? 'Added to favorites' : 'Removed from favorites'),
                    duration: const Duration(seconds: 1),
                  ));
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  // Helper method to format view count
  String _formatViewsCount(int views) {
    if (views >= 1000000) {
      return '${(views / 1000000).toStringAsFixed(1)}M';
    } else if (views >= 1000) {
      return '${(views / 1000).toStringAsFixed(1)}K';
    }
    return views.toString();
  }

  // Helper method to get available facilities as icons
  List<Widget> _getAvailableFacilities(Map<String, dynamic> facilities) {
    final facilityIcons = <Widget>[];
    final facilityIconsMap = {
      'swimming_pool': Icons.pool,
      'gym': Icons.fitness_center,
      'parking': Icons.local_parking,
      'security': Icons.security,
      'garden': Icons.nature,
      'playground': Icons.child_friendly,
      'elevator': Icons.elevator,
      'wifi': Icons.wifi,
      'air_conditioning': Icons.ac_unit,
      'heating': Icons.thermostat,
    };

    for (var entry in facilities.entries) {
      if (entry.value == true && facilityIconsMap.containsKey(entry.key)) {
        facilityIcons.add(
          Tooltip(
            message: _getFacilityDisplayName(entry.key),
            child: Icon(
              facilityIconsMap[entry.key]!,
              size: 16,
              color: Colors.green.shade600,
            ),
          ),
        );
      }
    }

    // Limit to 5 icons for display
    return facilityIcons.length > 5 ? facilityIcons.sublist(0, 5) : facilityIcons;
  }

  // Helper method to get facility display names
  String _getFacilityDisplayName(String facilityKey) {
    final displayNames = {
      'swimming_pool': 'Swimming Pool',
      'gym': 'Gym',
      'parking': 'Parking',
      'security': 'Security',
      'garden': 'Garden',
      'playground': 'Playground',
      'elevator': 'Elevator',
      'wifi': 'WiFi',
      'air_conditioning': 'Air Conditioning',
      'heating': 'Heating',
    };
    return displayNames[facilityKey] ?? facilityKey.replaceAll('_', ' ');
  }

  // Build pagination controls widget
  Widget _buildPaginationControls(ThemeData theme) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16.0),
      child: Column(
        children: [
          // Pagination buttons
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                // Previous button
                ElevatedButton.icon(
                  onPressed: _currentPage > 1 ? _previousPage : null,
                  icon: Icon(Icons.arrow_back, color: _currentPage > 1 ? theme.colorScheme.onPrimary : Colors.grey),
                  label: Text(
                    'Previous',
                    style: TextStyle(
                      color: _currentPage > 1 ? theme.colorScheme.onPrimary : Colors.grey,
                    ),
                  ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: _currentPage > 1 ? theme.colorScheme.primary : Colors.grey.shade300,
                    disabledBackgroundColor: Colors.grey.shade300,
                  ),
                ),
                const SizedBox(width: 8),

                // Page number buttons
                ..._buildPageNumbers(theme),

                const SizedBox(width: 8),

                // Next button
                ElevatedButton.icon(
                  onPressed: _currentPage < _totalPages ? _nextPage : null,
                  label: Text(
                    'Next',
                    style: TextStyle(
                      color: _currentPage < _totalPages ? theme.colorScheme.onPrimary : Colors.grey,
                    ),
                  ),
                  icon: Icon(Icons.arrow_forward, color: _currentPage < _totalPages ? theme.colorScheme.onPrimary : Colors.grey),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: _currentPage < _totalPages ? theme.colorScheme.primary : Colors.grey.shade300,
                    disabledBackgroundColor: Colors.grey.shade300,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 8),
          // Page info
          Text(
            'Page $_currentPage of $_totalPages',
            style: TextStyle(
              fontSize: 12,
              color: theme.colorScheme.onSurface.withOpacity(0.7),
            ),
          ),
        ],
      ),
    );
  }

  // Build page number buttons
  List<Widget> _buildPageNumbers(ThemeData theme) {
    List<Widget> pageButtons = [];
    int totalPages = _totalPages;
    int maxVisiblePages = 5;

    // Calculate which pages to show
    int startPage = 1;
    int endPage = totalPages;

    if (totalPages > maxVisiblePages) {
      startPage = (_currentPage - 2).clamp(1, totalPages - maxVisiblePages + 1);
      endPage = (startPage + maxVisiblePages - 1).clamp(maxVisiblePages, totalPages);
    }

    // Show first page if not visible
    if (startPage > 1) {
      pageButtons.add(
        ElevatedButton(
          onPressed: () => _goToPage(1),
          style: ElevatedButton.styleFrom(
            backgroundColor: Colors.transparent,
            elevation: 0,
            side: BorderSide(color: theme.colorScheme.primary),
          ),
          child: Text(
            '1',
            style: TextStyle(color: theme.colorScheme.primary),
          ),
        ),
      );
      pageButtons.add(
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 4.0),
          child: Text('...', style: TextStyle(color: theme.colorScheme.onSurface)),
        ),
      );
    }

    // Show page numbers
    for (int i = startPage; i <= endPage; i++) {
      pageButtons.add(
        ElevatedButton(
          onPressed: () => _goToPage(i),
          style: ElevatedButton.styleFrom(
            backgroundColor: _currentPage == i ? theme.colorScheme.primary : Colors.transparent,
            elevation: 0,
            side: BorderSide(
              color: _currentPage == i ? theme.colorScheme.primary : theme.colorScheme.primary,
            ),
          ),
          child: Text(
            '$i',
            style: TextStyle(
              color: _currentPage == i ? theme.colorScheme.onPrimary : theme.colorScheme.primary,
            ),
          ),
        ),
      );
      if (i < endPage) {
        pageButtons.add(const SizedBox(width: 4));
      }
    }

    // Show last page if not visible
    if (endPage < totalPages) {
      pageButtons.add(
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 4.0),
          child: Text('...', style: TextStyle(color: theme.colorScheme.onSurface)),
        ),
      );
      pageButtons.add(
        ElevatedButton(
          onPressed: () => _goToPage(totalPages),
          style: ElevatedButton.styleFrom(
            backgroundColor: Colors.transparent,
            elevation: 0,
            side: BorderSide(color: theme.colorScheme.primary),
          ),
          child: Text(
            '$totalPages',
            style: TextStyle(color: theme.colorScheme.primary),
          ),
        ),
      );
    }

    return pageButtons;
  }
}