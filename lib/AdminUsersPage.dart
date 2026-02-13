import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:intl/intl.dart';

class AdminUsersPage extends StatefulWidget {
  const AdminUsersPage({super.key});

  @override
  State<AdminUsersPage> createState() => _AdminUsersPageState();
}

class _AdminUsersPageState extends State<AdminUsersPage> {
  final supabase = Supabase.instance.client;
  final TextEditingController _searchController = TextEditingController();
  String _searchQuery = '';
  bool _isLoading = true;
  List<Map<String, dynamic>> _users = [];
  List<Map<String, dynamic>> _filteredUsers = [];

  @override
  void initState() {
    super.initState();
    _loadUsers();
    _searchController.addListener(() {
      setState(() {
        _searchQuery = _searchController.text;
        _filterUsers();
      });
    });
  }

  Future<void> _loadUsers() async {
    try {
      setState(() => _isLoading = true);

      // Fetch users from your users table
      final response = await supabase
          .from('users')
          .select('*')
          .order('created_at', ascending: false);

      setState(() {
        _users = List<Map<String, dynamic>>.from(response);
        _filteredUsers = _users;
        _isLoading = false;
      });
    } catch (e) {
      debugPrint('Error loading users: $e');
      setState(() => _isLoading = false);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Failed to load users')),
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
              if (user['profile_picture'] != null)
                Center(
                  child: CircleAvatar(
                    radius: 40,
                    backgroundImage: NetworkImage(user['profile_picture']),
                  ),
                ),
              const SizedBox(height: 16),
              _buildDetailRow('Email', user['email'] ?? 'Not provided'),
              _buildDetailRow('Phone', user['phone_number'] ?? 'Not provided'),
              _buildDetailRow(
                  'Joined',
                  user['created_at'] != null
                      ? DateFormat.yMMMd().add_jm().format(
                      DateTime.parse(user['created_at']).toLocal())
                      : 'Unknown'
              ),
              _buildDetailRow(
                  'User ID',
                  user['uid'] ?? user['uid']?.toString() ?? 'N/A',
                  isId: true
              ),
              if (user['is_admin'] != null)
                _buildDetailRow(
                  'Role',
                  user['is_admin'] == true ? 'Admin' : 'User',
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
    final userId = user['uid'] ?? user['id'];
    final currentStatus = user['is_admin'] ?? false;
    final newStatus = !currentStatus;

    try {
      await supabase
          .from('users')
          .update({'is_admin': newStatus})
          .eq('uid', userId);

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            '${user['first_name']} is now ${newStatus ? 'admin' : 'regular user'}',
          ),
        ),
      );

      // Reload users to reflect the change
      await _loadUsers();
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Failed to update user: $e')),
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
    try {
      final userId = user['uid'] ?? user['id'];
      await supabase.from('users').delete().eq('uid', userId);

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('User ${user['first_name']} deleted')),
      );

      // Reload the user list
      await _loadUsers();
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Failed to delete user: $e')),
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

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }
}