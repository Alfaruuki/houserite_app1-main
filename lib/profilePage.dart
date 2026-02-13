import 'package:flutter/material.dart';
import 'package:houseriteapp/mylistings.dart';
import 'package:image_picker/image_picker.dart';
import 'dart:typed_data';
import 'supabase_client.dart';
import 'package:provider/provider.dart';
import 'package:houseriteapp/ThemeProvider.dart';

class ProfilePage extends StatefulWidget {
  const ProfilePage({super.key});

  @override
  State<ProfilePage> createState() => _ProfilePageState();
}

class _ProfilePageState extends State<ProfilePage> {
  Uint8List? _profileImageBytes;
  String? _profileImageUrl;
  bool _isLoading = false;
  Map<String, dynamic>? _userData;
  String? _errorMessage;
  bool _isAdmin = false;

  @override
  void initState() {
    super.initState();
    _loadUserData();
  }

  Future<void> _loadUserData() async {
    final user = supabase.auth.currentUser;
    if (user == null) {
      setState(() {
        _errorMessage = 'No user logged in';
      });
      return;
    }

    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final data = await supabase
          .from('users')
          .select()
          .eq('uid', user.id)
          .maybeSingle();

      if (data == null) {
        setState(() {
          _errorMessage = 'User profile not found';
        });
        return;
      }

      setState(() {
        _userData = data;
        _profileImageUrl = _userData!['profile_picture_url'] as String?;
        _isAdmin = _userData!['is_admin'] ?? false;
      });
    } catch (e) {
      setState(() {
        _errorMessage = 'Failed to load user data: $e';
      });
    } finally {
      setState(() {
        _isLoading = false;
      });
    }
  }

  Future<void> _pickImage() async {
    try {
      final pickedImage = await ImagePicker().pickImage(
        source: ImageSource.gallery,
        imageQuality: 85,
      );

      if (pickedImage != null) {
        final bytes = await pickedImage.readAsBytes();
        setState(() {
          _profileImageBytes = bytes;
        });
        await _uploadProfileImage(bytes);
      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Failed to pick image: $e')),
      );
    }
  }

  Future<void> _uploadProfileImage(Uint8List imageBytes) async {
    final user = supabase.auth.currentUser;
    if (user == null) return;

    setState(() {
      _isLoading = true;
    });

    try {
      final filePath = '${user.id}.jpg';
      await supabase.storage
          .from('profile-pictures')
          .uploadBinary(filePath, imageBytes);

      final downloadUrl = supabase.storage
          .from('profile-pictures')
          .getPublicUrl(filePath);

      await supabase
          .from('users')
          .update({'profile_picture_url': downloadUrl})
          .eq('uid', user.id);

      setState(() {
        _profileImageUrl = downloadUrl;
      });
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Upload failed: $e')),
      );
    } finally {
      setState(() {
        _isLoading = false;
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
            child: const Text('LOGOUT',
                style: TextStyle(color: Colors.red)),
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
            child: const Text('LOGOUT',
                style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );

    if (result == 'logout') {
      await supabase.auth.signOut();
      Navigator.pushNamedAndRemoveUntil(context, '/login', (_) => false);
    } else if (result == 'admin' && _isAdmin) {
      Navigator.pushNamedAndRemoveUntil(
          context, '/admin/dashboard', (_) => false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final themeProvider = Provider.of<ThemeProvider>(context);
    final theme = Theme.of(context);

    return Scaffold(
      backgroundColor: theme.colorScheme.surface,
      appBar: AppBar(
        backgroundColor: theme.appBarTheme.backgroundColor,
        elevation: 0,
        title: Row(
          children: [
            Text('Profile',
                style: TextStyle(color: theme.appBarTheme.foregroundColor)),
            if (_isAdmin)
              Padding(
                padding: const EdgeInsets.only(left: 8.0),
                child: Container(
                  padding:
                  const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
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
        iconTheme: IconThemeData(color: theme.appBarTheme.foregroundColor),
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              // Profile Image Section
              Column(
                children: [
                  GestureDetector(
                    onTap: _pickImage,
                    child: Stack(
                      alignment: Alignment.center,
                      children: [
                        CircleAvatar(
                          radius: 50,
                          backgroundColor: Colors.grey[300],
                          backgroundImage: _profileImageUrl != null
                              ? NetworkImage(_profileImageUrl!)
                              : (_profileImageBytes != null
                              ? MemoryImage(_profileImageBytes!)
                              : null),
                          child: _profileImageUrl == null &&
                              _profileImageBytes == null
                              ? Icon(Icons.person, size: 50,
                              color: theme.iconTheme.color)
                              : null,
                        ),
                        Positioned(
                          bottom: 0,
                          right: 0,
                          child: Container(
                            padding: const EdgeInsets.all(4),
                            decoration: BoxDecoration(
                              color: theme.colorScheme.primary,
                              shape: BoxShape.circle,
                            ),
                            child: Icon(Icons.camera_alt, size: 15,
                                color: Colors.white),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 20),

                  // User Info Section
                  if (_errorMessage != null)
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 8.0),
                      child: Text(
                        _errorMessage!,
                        style: TextStyle(color: theme.colorScheme.error),
                        textAlign: TextAlign.center,
                      ),
                    )
                  else
                    if (_userData != null)
                      Column(
                        children: [
                          Text(
                            '${_userData!['first_name'] ??
                                ''} ${_userData!['last_name'] ?? ''}'
                                .trim()
                                .isEmpty
                                ? 'No Name Provided'
                                : '${_userData!['first_name'] ??
                                ''} ${_userData!['last_name'] ?? ''}'.trim(),
                            style: TextStyle(
                              fontSize: 20,
                              fontWeight: FontWeight.bold,
                              color: theme.colorScheme.onSurface,
                            ),
                            textAlign: TextAlign.center,
                          ),
                          const SizedBox(height: 8),
                          Text(
                            _userData!['email'] ?? 'No email provided',
                            style: TextStyle(
                              fontSize: 14,
                              color: theme.colorScheme.onSurface.withOpacity(
                                  0.7),
                            ),
                            textAlign: TextAlign.center,
                          ),
                        ],
                      )
                    else
                      Text(
                        'No user data available',
                        style: TextStyle(color: theme.colorScheme.onSurface),
                        textAlign: TextAlign.center,
                      ),
                ],
              ),

              const SizedBox(height: 40),

              // Menu Items Section
              Column(
                children: [
                  _buildMenuItem(
                    icon: Icons.home_work_outlined,
                    title: 'My Listings',
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                            builder: (context) => const MyListingsPage()),
                      );
                    },
                  ),
                  const SizedBox(height: 12),

                  _buildThemeSwitch(themeProvider, theme),
                  const SizedBox(height: 12),

                  const SizedBox(height: 40),

                  // Logout Button
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      onPressed: _showLogoutDialog,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: theme.colorScheme.primary,
                        minimumSize: const Size.fromHeight(50),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      child: Text(
                        'Log Out',
                        style: TextStyle(
                          color: theme.colorScheme.onPrimary,
                          fontSize: 16,
                        ),
                      ),
                    ),
                  ),

                  // Add bottom padding
                  SizedBox(height: MediaQuery.of(context).padding.bottom + 16),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildThemeSwitch(ThemeProvider themeProvider, ThemeData theme) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      decoration: BoxDecoration(
        color: theme.cardColor,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          Icon(
            themeProvider.isDarkMode ? Icons.dark_mode : Icons.light_mode,
            color: theme.colorScheme.primary,
          ),
          const SizedBox(width: 16),
          Text(
            'Dark Mode',
            style: TextStyle(
              fontSize: 16,
              color: theme.colorScheme.onSurface,
            ),
          ),
          const Spacer(),
          Switch(
            value: themeProvider.isDarkMode,
            onChanged: (value) {
              themeProvider.toggleTheme(value);
            },
            activeThumbColor: theme.colorScheme.primary,
          ),
        ],
      ),
    );
  }

  Widget _buildMenuItem({
    required IconData icon,
    required String title,
    required VoidCallback onTap,
  }) {
    final theme = Theme.of(context);

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        decoration: BoxDecoration(
          color: theme.cardColor,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Row(
          children: [
            Icon(icon, color: theme.colorScheme.primary),
            const SizedBox(width: 16),
            Text(
              title,
              style: TextStyle(
                fontSize: 16,
                color: theme.colorScheme.onSurface,
              ),
            ),
            const Spacer(),
            Icon(
              Icons.arrow_forward_ios,
              size: 16,
              color: theme.iconTheme.color,
            ),
          ],
        ),
      ),
    );
  }
}