import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:houseriteapp/profilePage.dart';
import 'package:houseriteapp/MessagesPage.dart';
import 'package:houseriteapp/menuPage.dart';
import 'package:houseriteapp/savedPage.dart';
import 'dart:async';
import 'package:provider/provider.dart';
import 'package:houseriteapp/ThemeProvider.dart';

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  String _userFirstName = '';
  int _unreadMessageCount = 0;
  StreamSubscription<List<Map<String, dynamic>>>? _messageSubscription;

  // Track viewed properties to avoid duplicate increments
  final Set<String> _viewedProperties = {};

  final supabase = Supabase.instance.client;

  int _currentIndex = 0;
  bool _showMenu = false;
  bool _isAdmin = false;
  bool _loadingUser = true;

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

  @override
  void initState() {
    super.initState();
    _loadUserData();
    _setupMessageListener();
    _setupRealtimeSubscription();
  }

  void _setupRealtimeSubscription() {
    final user = supabase.auth.currentUser;
    if (user == null) return;

    supabase.channel('conversations')
        .onPostgresChanges(
      event: PostgresChangeEvent.all,
      schema: 'public',
      table: 'conversations',
      filter: PostgresChangeFilter(
        type: PostgresChangeFilterType.eq,
        column: 'user_id',
        value: user.id,
      ),
      callback: (payload) {
        _refreshMessageCount();
      },
    )
        .subscribe();
  }

  void _setupMessageListener() {
    final user = supabase.auth.currentUser;
    if (user == null) return;

    _messageSubscription?.cancel();

    _messageSubscription = supabase
        .from('conversations')
        .stream(primaryKey: ['id'])
        .eq('user_id', user.id)
        .listen((conversations) {
      int unreadCount = 0;

      for (var conversation in conversations) {
        final messages = List<Map<String, dynamic>>.from(conversation['messages'] ?? []);
        final unreadAdminMessages = messages.where((message) =>
        message['is_admin'] == true &&
            message['is_read'] != true &&
            message['sender_id'] != user.id).length;

        unreadCount += unreadAdminMessages;
      }

      if (mounted) {
        setState(() {
          _unreadMessageCount = unreadCount;
        });
      }
    });
  }

  // Method to increment view count for a property
  Future<void> _incrementPropertyViews(String propertyId) async {
    try {
      // Check if user has already viewed this property in this session
      if (_viewedProperties.contains(propertyId)) {
        return;
      }

      // Increment the view count in Supabase
      await supabase.rpc('increment_property_views', params: {'property_id': propertyId});

      // Add to viewed properties set
      _viewedProperties.add(propertyId);
    } catch (e) {
      debugPrint('Error incrementing view count: $e');
    }
  }

  void _refreshMessageCount() {
    final user = supabase.auth.currentUser;
    if (user == null) return;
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

  // Updated stream with filter support
  Stream<List<Map<String, dynamic>>> get _filteredPropertiesStream {
    try {
      return supabase
          .from('properties')
          .stream(primaryKey: ['uid'])
          .eq('status', 'approved')
          .map((properties) {
        // Filter out sold properties first
        final approvedProperties = properties.where((property) {
          return property['status'] != 'sold';
        }).toList();

        return _applyFilters(approvedProperties);
      });
    } catch (e) {
      debugPrint('Error streaming properties: $e');
      return Stream.value([]);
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
        final listingType = property['listingType']?.toString().toLowerCase() ?? '';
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
        return property['listingType']?.toString().toLowerCase() ==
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
  void _onSearchChanged(String value) {
    // Cancel previous timer if it exists
    _searchDebounceTimer?.cancel();

    // Start a new timer that will trigger after 2 seconds of inactivity
    _searchDebounceTimer = Timer(const Duration(seconds: 2), () {
      if (mounted) {
        setState(() {
          _filters['searchQuery'] = value;
        });
      }
    });
  }

  Future<void> _loadUserData() async {
    final user = supabase.auth.currentUser;
    if (user == null) {
      setState(() => _loadingUser = false);
      return;
    }

    try {
      final res = await supabase
          .from('users')
          .select('first_name,is_admin')
          .eq('uid', user.id)
          .maybeSingle();

      final userRes = await supabase
          .from('users')
          .select('first_name')
          .eq('uid', user.id)
          .maybeSingle();

      setState(() {
        _isAdmin = res?['is_admin'] ?? false;
        _userFirstName = userRes?['first_name'] ?? '';
        _loadingUser = false;
      });
    } catch (e) {
      debugPrint('Error loading admin status: $e');
      setState(() {
        _isAdmin = false;
        _userFirstName = '';
        _loadingUser = false;
      });
    }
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
      await supabase.auth.signOut();
      Navigator.pushNamedAndRemoveUntil(context, '/login', (_) => false);
    } else if (result == 'admin' && _isAdmin) {
      Navigator.pushNamedAndRemoveUntil(context, '/admin/dashboard', (_) => false);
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
        await supabase.auth.signOut();
        Navigator.pushNamedAndRemoveUntil(context, '/login', (_) => false);
        return true;
      } else if (result == 'admin') {
        Navigator.pushNamedAndRemoveUntil(context, '/admin/dashboard', (_) => false);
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
        await supabase.auth.signOut();
        Navigator.pushNamedAndRemoveUntil(context, '/login', (_) => false);
        return true;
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
  void dispose() {
    _messageSubscription?.cancel();
    _searchDebounceTimer?.cancel(); // Cancel the timer when widget disposes
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final themeProvider = Provider.of<ThemeProvider>(context);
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
                child: StreamBuilder<List<Map<String, dynamic>>>(
                  stream: _filteredPropertiesStream,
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
                        if (properties.isEmpty)
                          Padding(
                            padding: EdgeInsets.all(16.0),
                            child: Text(
                              'No properties found matching your filters',
                              style: TextStyle(fontSize: 16, color: theme.colorScheme.onSurface),
                            ),
                          )
                        else
                          ..._buildPropertyListings(properties, theme),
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
                setState(() {
                  _unreadMessageCount = 0;
                });
                _setupMessageListener();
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
      final imageUrls = (property['image_urls'] as List<dynamic>?)?.cast<String>() ?? [];
      final imageUrl = imageUrls.isNotEmpty ? imageUrls[0] : 'assets/placeholder.jpg';
      final propertyId = property['uid']?.toString() ?? '';
      final shortId = propertyId.length >= 4 ? propertyId.substring(0, 4).toUpperCase() : propertyId;

      // Get view count from property
      final viewsCount = property['views_count'] as int? ?? 0;

      return Column(
        children: [
          _buildPropertyCard(
            property: property,
            imageUrl: imageUrl,
            title: property['title'] ?? '',
            description: property['description'] ?? '',
            location: property['location'] ?? '',
            listingType: property['listingType'] ?? '',
            propertyId: propertyId,
            shortId: shortId,
            allImageUrls: imageUrls,
            viewsCount: viewsCount, // Pass the view count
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
    required int viewsCount, // Add viewsCount parameter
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

    // Increment view count when card is tapped
    void onCardTap() {
      // Increment view count
      _incrementPropertyViews(propertyId);

      // Navigate to detail page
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
        'viewsCount': viewsCount + 1, // Increment locally for immediate feedback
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
}