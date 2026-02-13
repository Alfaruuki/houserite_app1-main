import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:houseriteapp/Service/api_service.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';

class AdminUsersPage extends StatefulWidget {
  const AdminUsersPage({super.key});

  @override
  State<AdminUsersPage> createState() => _AdminUsersPageState();
}

class _AdminUsersPageState extends State<AdminUsersPage> {
  final _secureStorage = const FlutterSecureStorage();
  final TextEditingController _searchController = TextEditingController();
  String _searchQuery = '';
  bool _isLoading = true;
  String? _token;
  List<Map<String, dynamic>> _users = [];
  List<Map<String, dynamic>> _filteredUsers = [];
  
  static const String apiUrl = 'https://houserite-app1-main-195491650631.europe-west4.run.app/api/v1';

  @override
  void initState() {
    super.initState();
    _loadToken();
    _searchController.addListener(() {
      setState(() {
        _searchQuery = _searchController.text;
        _filterUsers();
      });
    });
  }

  Future<void> _loadToken() async {
    _token = await _secureStorage.read(key: 'auth_token');
    if (_token != null && mounted) {
      await _loadUsers();
    } else {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Authentication token not found')),
        );
      }
    }
  }

  Future<void> _loadUsers() async {
    if (_token == null) return;
    
    try {
      setState(() => _isLoading = true);

      // Fetch users from API
      final response = await ApiService.getUsers(token: _token!);

      setState(() {
        _users = response;
        _filteredUsers = _users;
        _isLoading = false;
      });
    } catch (e) {
      debugPrint('Error loading users: $e');
      setState(() => _isLoading = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Failed to load users: ${e.toString()}')),
      );
    }
  }

  void _filterUsers() {
    if (_searchQuery.isEmpty) {
      setState(() => _filteredUsers = _users);
      return;
    }

    final query = _searchQuery.toLowerCase();
    setState(() {
      _filteredUsers = _users.where((user) {
        final firstName = user['first_name']?.toString().toLowerCase() ?? '';
        final lastName = user['last_name']?.toString().toLowerCase() ?? '';
        final email = user['email']?.toString().toLowerCase() ?? '';
        final phone = user['phone_number']?.toString().toLowerCase() ?? '';

        return firstName.contains(query) ||
            lastName.contains(query) ||
            email.contains(query) ||
            phone.contains(query);
      }).toList();
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _showUserDetails(Map<String, dynamic> user) async {
    await showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('${user['first_name']} ${user['last_name']}'),
        content: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              // Profile Picture
              Center(
                child: CircleAvatar(
                  radius: 50,
                  backgroundColor: Colors.grey[300],
                  backgroundImage: user['profile_picture_url'] != null && user['profile_picture_url'].toString().isNotEmpty
                      ? NetworkImage(user['profile_picture_url'])
                      : null,
                  child: user['profile_picture_url'] == null || user['profile_picture_url'].toString().isEmpty
                      ? Icon(Icons.person, size: 50, color: Colors.grey[700])
                      : null,
                ),
              ),
              const SizedBox(height: 20),

              // Full Name
              _buildDetailRow('Full Name', '${user['first_name']} ${user['last_name']}'),
              
              // Email
              _buildDetailRow('Email', user['email'] ?? 'Not provided'),
              
              // Phone
              _buildDetailRow('Phone', user['phone_number'] ?? 'Not provided'),
              
              // Address
              if (user['address'] != null && user['address'].toString().isNotEmpty)
                _buildDetailRow('Address', user['address'] ?? 'Not provided'),
              
              // City
              if (user['city'] != null && user['city'].toString().isNotEmpty)
                _buildDetailRow('City', user['city'] ?? 'Not provided'),
              
              // State
              if (user['state'] != null && user['state'].toString().isNotEmpty)
                _buildDetailRow('State', user['state'] ?? 'Not provided'),
              
              // Date of Birth
              if (user['date_of_birth'] != null && user['date_of_birth'].toString().isNotEmpty)
                _buildDetailRow('Date of Birth', user['date_of_birth'] ?? 'Not provided'),
              
              // User Type
              _buildDetailRow('User Type', user['user_type'] ?? 'Not provided'),
              
              // Email Verified
              _buildDetailRow(
                'Email Verified',
                user['email_verified'] == true ? '✓ Verified' : '✗ Not Verified',
              ),
              
              // Role
              _buildDetailRow(
                'Role',
                user['is_admin'] == true ? 'Administrator' : 'Regular User',
              ),
              
              // Account Status
              _buildDetailRow(
                'Account Status',
                user['is_active'] == true ? 'Active' : 'Inactive',
              ),
              
              // User ID
              _buildDetailRow(
                  'User ID',
                  user['id'] ?? user['uid']?.toString() ?? 'N/A',
                  isId: true
              ),
              
              // Joined Date
              if (user['created_at'] != null)
                _buildDetailRow(
                    'Joined',
                    DateFormat.yMMMd().add_jm().format(
                        DateTime.parse(user['created_at']).toLocal())
                ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }

  Widget _buildDetailRow(String label, String value, {bool isId = false}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4.0),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '$label: ',
            style: const TextStyle(fontWeight: FontWeight.bold),
          ),
          Expanded(
            child: Text(
              value,
              style: isId ? const TextStyle(fontFamily: 'monospace') : null,
              softWrap: true,
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _toggleAdminStatus(Map<String, dynamic> user) async {
    if (_token == null) return;
    
    final userId = user['id'];
    final isCurrentlyAdmin = user['is_admin'] == true;
    final newAdminStatus = !isCurrentlyAdmin;
    
    try {
      final response = await http.put(
        Uri.parse('$apiUrl/admin/users/$userId/toggle-admin'),
        headers: {
          'Authorization': 'Bearer $_token',
          'Content-Type': 'application/json',
        },
        body: jsonEncode({'is_admin': newAdminStatus}),
      );

      if (response.statusCode == 200) {
        // Update local state
        setState(() {
          final index = _users.indexWhere((u) => u['id'] == userId);
          if (index != -1) {
            _users[index]['is_admin'] = newAdminStatus;
            _filterUsers();
          }
        });
        
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              newAdminStatus
                  ? '${user['first_name']} is now an admin'
                  : '${user['first_name']} is no longer an admin',
            ),
            duration: const Duration(seconds: 2),
          ),
        );
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to update admin status: ${response.statusCode}')),
        );
      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error updating admin status: $e')),
      );
    }
  }

  Future<void> _confirmDeleteUser(Map<String, dynamic> user) async {
    final result = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete User'),
        content: Text(
          'Are you sure you want to delete ${user['first_name']} ${user['last_name']}? '
              'This action cannot be undone.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Delete', style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );

    if (result == true) {
      await _deleteUser(user);
    }
  }

  Future<void> _deleteUser(Map<String, dynamic> user) async {
    if (_token == null) return;
    
    final userId = user['id'];
    
    try {
      final response = await http.delete(
        Uri.parse('$apiUrl/admin/users/$userId'),
        headers: {
          'Authorization': 'Bearer $_token',
          'Content-Type': 'application/json',
        },
      );

      if (response.statusCode == 200) {
        // Remove from local state
        setState(() {
          _users.removeWhere((u) => u['id'] == userId);
          _filterUsers();
        });
        
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('${user['first_name']} ${user['last_name']} has been deleted'),
            duration: const Duration(seconds: 2),
          ),
        );
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to delete user: ${response.statusCode}')),
        );
      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error deleting user: $e')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('User Management'),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: _loadUsers,
          ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(16.0),
            child: TextField(
              controller: _searchController,
              decoration: InputDecoration(
                hintText: 'Search users...',
                prefixIcon: const Icon(Icons.search),
                filled: true,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide.none,
                ),
              ),
            ),
          ),
          Expanded(
            child: _isLoading
                ? const Center(child: CircularProgressIndicator())
                : _filteredUsers.isEmpty
                ? Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(Icons.people_outline, size: 64, color: Colors.grey),
                  const SizedBox(height: 16),
                  Text(
                    _searchQuery.isEmpty
                        ? 'No users found'
                        : 'No users matching "$_searchQuery"',
                    style: const TextStyle(fontSize: 18),
                  ),
                  if (_searchQuery.isNotEmpty)
                    TextButton(
                      onPressed: () {
                        _searchController.clear();
                        setState(() => _searchQuery = '');
                      },
                      child: const Text('Clear search'),
                    ),
                ],
              ),
            )
                : ListView.builder(
              itemCount: _filteredUsers.length,
              itemBuilder: (context, index) {
                final user = _filteredUsers[index];
                return _buildUserCard(user);
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildUserCard(Map<String, dynamic> user) {
    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: ListTile(
        leading: CircleAvatar(
          radius: 24,
          backgroundImage: user['profile_picture'] != null
              ? NetworkImage(user['profile_picture'])
              : const AssetImage('assets/placeholder.jpg') as ImageProvider,
        ),
        title: Text(
          '${user['first_name']} ${user['last_name']}',
          style: const TextStyle(fontWeight: FontWeight.bold),
        ),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(user['email'] ?? 'No email'),
            if (user['phone_number'] != null)
              Text(user['phone_number']),
            if (user['is_admin'] == true)
              const Text(
                'Admin',
                style: TextStyle(color: Colors.blue, fontWeight: FontWeight.bold),
              ),
          ],
        ),
        trailing: PopupMenuButton<String>(
          onSelected: (value) {
            if (value == 'details') {
              _showUserDetails(user);
            } else if (value == 'toggle_admin') {
              _toggleAdminStatus(user);
            } else if (value == 'delete') {
              _confirmDeleteUser(user);
            }
          },
          itemBuilder: (context) => [
            const PopupMenuItem(
              value: 'details',
              child: Text('View Details'),
            ),
            PopupMenuItem(
              value: 'toggle_admin',
              child: Text(user['is_admin'] == true ? 'Remove Admin' : 'Make Admin'),
            ),
            const PopupMenuItem(
              value: 'delete',
              child: Text('Delete User', style: TextStyle(color: Colors.red)),
            ),
          ],
        ),
        onTap: () => _showUserDetails(user),
      ),
    );
  }

}