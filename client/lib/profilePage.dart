import 'package:flutter/material.dart';
import 'package:houseriteapp/mylistings.dart';
import 'package:image_picker/image_picker.dart';
import 'dart:typed_data';
import 'dart:convert';
import 'package:provider/provider.dart';
import 'package:houseriteapp/ThemeProvider.dart';
import 'package:houseriteapp/Service/api_service.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:houseriteapp/main.dart';
import 'package:houseriteapp/Service/notification_service.dart';
import 'package:firebase_messaging/firebase_messaging.dart';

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
  String? _token;
  final _secureStorage = const FlutterSecureStorage();

  // Push Notification preferences
  bool _notificationsEnabled = true;
  bool _propertyAlertsEnabled = true;
  bool _messageAlertsEnabled = true;

  @override
  void initState() {
    super.initState();
    _loadUserData();
    _loadNotificationPreferences();
    _registerDeviceToken();
  }

  Future<void> _registerDeviceToken() async {
    try {
      final token = await ApiService.getValidToken();
      final fcmToken = await NotificationService.registerDeviceToken(token: token);
      if (fcmToken != null) {
        debugPrint('✅ FCM Token registered: $fcmToken');
      }
    } catch (e) {
      debugPrint('Error registering device token: $e');
    }
  }

  Future<void> _loadNotificationPreferences() async {
    try {
      final token = await ApiService.getValidToken();
      if (token != null && token.isNotEmpty) {
        final prefs = await ApiService.getNotificationPreferences(token: token);

        setState(() {
          _notificationsEnabled = prefs['notifications_enabled'] ?? true;
          _propertyAlertsEnabled = prefs['property_alerts_enabled'] ?? true;
          _messageAlertsEnabled = prefs['message_alerts_enabled'] ?? true;
        });

        // Keep local cache in sync
        await _secureStorage.write(
            key: 'notifications_enabled', value: _notificationsEnabled.toString());
        await _secureStorage.write(
            key: 'property_alerts_enabled', value: _propertyAlertsEnabled.toString());
        await _secureStorage.write(
            key: 'message_alerts_enabled', value: _messageAlertsEnabled.toString());
        return;
      }

      // Fallback to local cache when unauthenticated
      final notificationsEnabled = await _secureStorage.read(key: 'notifications_enabled');
      final propertyAlertsEnabled = await _secureStorage.read(key: 'property_alerts_enabled');
      final messageAlertsEnabled = await _secureStorage.read(key: 'message_alerts_enabled');

      setState(() {
        _notificationsEnabled = notificationsEnabled == 'true';
        _propertyAlertsEnabled = propertyAlertsEnabled == 'true';
        _messageAlertsEnabled = messageAlertsEnabled == 'true';
      });
    } catch (e) {
      debugPrint('Error loading notification preferences: $e');
    }
  }

  Future<void> _saveNotificationPreference(String key, bool value) async {
    try {
      await _secureStorage.write(key: key, value: value.toString());
      debugPrint('Saved $key: $value');

      final token = await ApiService.getValidToken();
      if (token != null && token.isNotEmpty) {
        await NotificationService.updateNotificationPreferences(
          notificationsEnabled: _notificationsEnabled,
          propertyAlertsEnabled: _propertyAlertsEnabled,
          messageAlertsEnabled: _messageAlertsEnabled,
          newsletterEnabled: false,
          token: token,
        );
      }
    } catch (e) {
      debugPrint('Error saving notification preference: $e');
    }
  }

  Future<void> _requestNotificationPermission() async {
    try {
      // Request using NotificationService which handles FCM permissions
      final settings = await FirebaseMessaging.instance.requestPermission(
        alert: true,
        announcement: true,
        badge: true,
        criticalAlert: false,
        provisional: false,
        sound: true,
      );

      debugPrint('Notification permissions granted: ${settings.authorizationStatus}');

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Notification permissions updated'),
          duration: Duration(seconds: 2),
        ),
      );
    } catch (e) {
      debugPrint('Error requesting notification permission: $e');
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Failed to enable notifications: $e')),
      );
    }
  }

  Future<void> _loadUserData() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      // Get token from secure storage
      _token = await _secureStorage.read(key: 'auth_token');
      
      if (_token == null || _token!.isEmpty) {
        setState(() {
          _errorMessage = 'No authentication token found';
          _isLoading = false;
        });
        return;
      }

      // Fetch user data from FastAPI
      final userData = await ApiService.getCurrentUser(token: _token!);

      setState(() {
        _userData = userData;
        _profileImageUrl = userData['profile_picture_url'] as String?;
        _isAdmin = userData['is_admin'] ?? false;
        _isLoading = false;
      });
    } catch (e) {
      setState(() {
        _errorMessage = 'Failed to load user data: $e';
        _isLoading = false;
      });
    }
  }
  
  // Helper method to get the appropriate image provider based on image source
  ImageProvider? _getProfileImageProvider() {
    // If profile image is a base64 data URL
    if (_profileImageUrl != null && _profileImageUrl!.startsWith('data:image')) {
      try {
        final parts = _profileImageUrl!.split(',');
        if (parts.length != 2) {
          debugPrint('Invalid base64 data URL format');
          return null;
        }
        final base64Data = parts[1];
        // Validate and decode base64
        final imageBytes = base64Decode(base64Data);
        return MemoryImage(imageBytes);
      } catch (e) {
        debugPrint('Error decoding base64 image: $e');
        return null;
      }
    }
    
    // If profile image is a network URL
    if (_profileImageUrl != null && _profileImageUrl!.isNotEmpty && !_profileImageUrl!.startsWith('data:')) {
      return NetworkImage(_profileImageUrl!);
    }
    
    // If using local memory image
    if (_profileImageBytes != null) {
      return MemoryImage(_profileImageBytes!);
    }
    
    return null;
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
    setState(() {
      _isLoading = true;
    });

    try {
      // Get token
      String? token = _token ?? await _secureStorage.read(key: 'auth_token');
      
      if (token == null || token.isEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('No authentication token found')),
        );
        return;
      }

      // Convert image bytes to base64 data URL
      final base64Image = base64Encode(imageBytes);
      final dataUrl = 'data:image/jpeg;base64,$base64Image';
      
      debugPrint('Uploading image... Size: ${base64Image.length} characters');
      
      // Upload to FastAPI
      final response = await ApiService.updateProfilePicture(
        pictureUrl: dataUrl,
        token: token,
      );
      
      if (response.isNotEmpty) {
        setState(() {
          _profileImageBytes = imageBytes;
          _profileImageUrl = dataUrl;
        });
        
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Profile image updated successfully!')),
        );
      }
    } catch (e) {
      debugPrint('Upload error: $e');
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
      try {
        // Revoke refresh token server-side and clear both tokens from storage
        await ApiService.logout();
        await _secureStorage.delete(key: 'user_data');
        
        debugPrint('✅ Secure storage cleared');
        
        // Clear all cached state data
        setState(() {
          _userData = null;
          _profileImageUrl = null;
          _profileImageBytes = null;
          _errorMessage = null;
          _token = null;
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
        
        // Clear the entire navigation stack and go to landing page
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
      Navigator.of(context).pushNamedAndRemoveUntil(
        '/admin/dashboard',
        (route) => false,
      );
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
                          backgroundImage: _getProfileImageProvider(),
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

                  // Notification Settings Section
                  _buildNotificationSettingsHeader(theme),
                  const SizedBox(height: 12),

                  _buildNotificationSwitch(
                    icon: Icons.notifications,
                    title: 'Push Notifications',
                    value: _notificationsEnabled,
                    onChanged: (value) {
                      setState(() => _notificationsEnabled = value);
                      _saveNotificationPreference('notifications_enabled', value);
                      if (value) {
                        _requestNotificationPermission();
                        _registerDeviceToken();
                      }
                    },
                    theme: theme,
                  ),
                  const SizedBox(height: 10),

                  _buildNotificationSwitch(
                    icon: Icons.home,
                    title: 'Property Alerts',
                    subtitle: 'New listings & price changes',
                    value: _propertyAlertsEnabled,
                    onChanged: (value) {
                      setState(() => _propertyAlertsEnabled = value);
                      _saveNotificationPreference('property_alerts_enabled', value);
                    },
                    theme: theme,
                  ),
                  const SizedBox(height: 10),

                  _buildNotificationSwitch(
                    icon: Icons.mail,
                    title: 'Message Alerts',
                    subtitle: 'New messages & inquiries',
                    value: _messageAlertsEnabled,
                    onChanged: (value) {
                      setState(() => _messageAlertsEnabled = value);
                      _saveNotificationPreference('message_alerts_enabled', value);
                    },
                    theme: theme,
                  ),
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

                  // Copyright & Version Footer
                  const SizedBox(height: 24),
                  Center(
                    child: Column(
                      children: [
                        Text(
                          'Copyright © 2026 Houserite',
                          style: TextStyle(
                            fontSize: 12,
                            color: theme.colorScheme.onSurface.withOpacity(0.6),
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'All rights reserved',
                          style: TextStyle(
                            fontSize: 11,
                            color: theme.colorScheme.onSurface.withOpacity(0.5),
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          'Version 1.0.3',
                          style: TextStyle(
                            fontSize: 11,
                            color: theme.colorScheme.onSurface.withOpacity(0.5),
                          ),
                        ),
                      ],
                    ),
                  ),
                  SizedBox(height: MediaQuery.of(context).padding.bottom + 24),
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

  Widget _buildNotificationSettingsHeader(ThemeData theme) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 12.0),
      child: Align(
        alignment: Alignment.centerLeft,
        child: Text(
          'Notification Settings',
          style: TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.bold,
            color: theme.colorScheme.primary,
          ),
        ),
      ),
    );
  }

  Widget _buildNotificationSwitch({
    required IconData icon,
    required String title,
    required bool value,
    required ValueChanged<bool> onChanged,
    required ThemeData theme,
    String? subtitle,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: theme.cardColor,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          Icon(icon, color: theme.colorScheme.primary),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: TextStyle(
                    fontSize: 16,
                    color: theme.colorScheme.onSurface,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                if (subtitle != null)
                  Padding(
                    padding: const EdgeInsets.only(top: 4.0),
                    child: Text(
                      subtitle,
                      style: TextStyle(
                        fontSize: 12,
                        color: theme.colorScheme.onSurface.withOpacity(0.6),
                      ),
                    ),
                  ),
              ],
            ),
          ),
          Switch(
            value: value,
            onChanged: onChanged,
            activeThumbColor: theme.colorScheme.primary,
          ),
        ],
      ),
    );
  }
}