import 'package:flutter/material.dart';
import 'package:houseriteapp/main.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:houseriteapp/Service/api_service.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';

class AdminDashboard extends StatefulWidget {
  const AdminDashboard({super.key});

  @override
  State<AdminDashboard> createState() => _AdminDashboardState();
}

class _AdminDashboardState extends State<AdminDashboard> {
  final _secureStorage = const FlutterSecureStorage();
  String? _token;
  
  // Badge counts
  int _pendingPropertiesCount = 0;
  int _pendingUsersCount = 0;
  int _totalUsersCount = 0;
  int _unreadConversationsCount = 0;
  int _feedbackCount = 0;
  double _averageRating = 0.0;
  bool _isLoadingCounts = true;

  static const String apiUrl = 'https://houseriteapp-main-backend-production.up.railway.app/api/v1';

  @override
  void initState() {
    super.initState();
    _loadToken();
  }

  Future<void> _loadToken() async {
    _token = await _secureStorage.read(key: 'auth_token');
    if (_token != null && mounted) {
      await _loadCounts();
    }
  }

  Future<void> _loadCounts() async {
    if (_token == null) return;

    try {
      // Fetch pending properties count
      final pendingProperties = await ApiService.getProperties(
        token: _token,
        status: 'pending',
        limit: 1,
      );

      // Fetch all users count
      final allUsers = await ApiService.getUsers(
        token: _token!,
      );

      // Fetch all properties to count other metrics
      final allProperties = await ApiService.getProperties(
        token: _token,
        limit: 100,
      );

      // Fetch unread conversation count
      int unreadCount = 0;
      try {
        final response = await http.get(
          Uri.parse('$apiUrl/admin/conversations'),
          headers: {
            'Authorization': 'Bearer $_token',
            'Content-Type': 'application/json',
          },
        );

        if (response.statusCode == 200) {
          final data = jsonDecode(response.body) as List;
          final conversations = data.cast<Map<String, dynamic>>();
          
          // Sum all unread user messages across all conversations
          for (var conversation in conversations) {
            final unreadMessages = conversation['unread_count'] ?? 0;
            unreadCount += unreadMessages as int;
          }
        }
      } catch (e) {
        debugPrint('Error fetching unread conversations: $e');
      }

      if (mounted) {
        setState(() {
          _pendingPropertiesCount = pendingProperties.length;
          _totalUsersCount = allUsers.length;
          _unreadConversationsCount = unreadCount;
          _isLoadingCounts = false;
        });
      }
    } catch (e) {
      debugPrint('Error loading dashboard counts: $e');
      if (mounted) {
        setState(() => _isLoadingCounts = false);
      }
    }
    
    // Load feedback/ratings (placeholder for future implementation)
    await _loadFeedbackMetrics();
  }

  Future<void> _loadFeedbackMetrics() async {
    // This will fetch feedback and ratings from the backend
    // For now, we'll use placeholder values
    try {
      // TODO: Replace with actual API call when feedback endpoints are available
      // final response = await http.get(
      //   Uri.parse('$apiUrl/admin/feedback'),
      //   headers: {'Authorization': 'Bearer $_token'},
      // );
      
      // Placeholder values - update when backend is ready
      if (mounted) {
        setState(() {
          _feedbackCount = 0; // Will be set from API
          _averageRating = 0.0; // Will be set from API
        });
      }
    } catch (e) {
      debugPrint('Error loading feedback metrics: $e');
    }
  }

  Future<void> _showLogoutDialog(BuildContext context) async {
    final result = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Logout Options'),
        content: const Text('Do you want to logout or switch to user view?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, 'switch'),
            child: const Text('Switch to User'),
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
      // Clear JWT token and app state
      await _secureStorage.delete(key: 'auth_token');
      
      final appState = context.findAncestorStateOfType<HouseriteAppState>();
      appState?.clearAuthState();

      if (mounted) {
        Navigator.pushNamedAndRemoveUntil(
          context,
          '/login',
          (route) => false,
        );
      }
    } else if (result == 'switch') {
      Navigator.pushNamedAndRemoveUntil(
        context,
        '/home',
        (route) => false,
      );
    }
  }

  Future<void> _refreshCounts() async {
    setState(() => _isLoadingCounts = true);
    await _loadCounts();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Admin Dashboard'),
        automaticallyImplyLeading: false,
        actions: [
          if (_isLoadingCounts)
            const Center(
              child: Padding(
                padding: EdgeInsets.symmetric(horizontal: 16.0),
                child: SizedBox(
                  width: 24,
                  height: 24,
                  child: CircularProgressIndicator(
                    valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                    strokeWidth: 2,
                  ),
                ),
              ),
            )
          else
            IconButton(
              icon: const Icon(Icons.refresh),
              onPressed: _refreshCounts,
              tooltip: 'Refresh counts',
            ),
          IconButton(
            icon: const Icon(Icons.logout),
            onPressed: () => _showLogoutDialog(context),
            tooltip: 'Logout',
          ),
        ],
      ),
      body: GridView.count(
        crossAxisCount: 2,
        padding: const EdgeInsets.all(16),
        childAspectRatio: 1.2,
        children: [
          _buildDashboardItem(
            context,
            icon: Icons.chat,
            label: 'Conversations',
            route: '/admin/conversations',
            badgeCount: _unreadConversationsCount,
          ),
          _buildDashboardItem(
            context,
            icon: Icons.home,
            label: 'Properties',
            route: '/admin/properties',
            badgeCount: _pendingPropertiesCount,
          ),
          _buildDashboardItem(
            context,
            icon: Icons.people,
            label: 'Users',
            route: '/admin/users',
            badgeCount: _totalUsersCount,
          ),
          _buildDashboardItem(
            context,
            icon: Icons.work,
            label: 'Careers',
            route: '/admin/careers',
          ),
          _buildDashboardItem(
            context,
            icon: Icons.analytics,
            label: 'Analytics',
            route: '/admin/analytics',
          ),
          _buildDashboardItem(
            context,
            icon: Icons.approval,
            label: 'Pending Approvals',
            route: '/admin/properties',
            badgeCount: _pendingPropertiesCount,
          ),
          _buildDashboardItem(
            context,
            icon: Icons.settings,
            label: 'Settings',
            route: '/admin/settings',
          ),
          _buildDashboardItem(
            context,
            icon: Icons.article,
            label: 'Content',
            route: '/admin/content',
          ),
          _buildDashboardItem(
            context,
            icon: Icons.book,
            label: 'Blog Management',
            route: '/admin/blog',
          ),
          _buildDashboardItem(
            context,
            icon: Icons.star_rate,
            label: 'Feedback & Ratings',
            route: '/admin/feedback',
            badgeCount: _feedbackCount,
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () => _showLogoutDialog(context),
        child: const Icon(Icons.logout),
      ),
    );
  }

  Widget _buildDashboardItem(
      BuildContext context, {
        required IconData icon,
        required String label,
        String? route,
        int badgeCount = 0,
        VoidCallback? onTap,
      }) {
    return Card(
      elevation: 2,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: onTap ?? () => Navigator.pushNamed(context, route!),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Stack(
                alignment: Alignment.topRight,
                children: [
                  Icon(icon, size: 36, color: Theme.of(context).primaryColor),
                  if (badgeCount > 0)
                    Positioned(
                      right: 0,
                      child: Container(
                        padding: const EdgeInsets.all(4),
                        decoration: const BoxDecoration(
                          color: Colors.red,
                          shape: BoxShape.circle,
                        ),
                        child: Text(
                          badgeCount.toString(),
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 12,
                          ),
                        ),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 12),
              Text(
                label,
                textAlign: TextAlign.center,
                style: const TextStyle(fontWeight: FontWeight.w500),
              ),
            ],
          ),
        ),
      ),
    );
  }
}