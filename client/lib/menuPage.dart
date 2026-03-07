import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:houseriteapp/ContactSupportPage.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'package:flutter/services.dart';


class MenuDrawer extends StatelessWidget {
  final VoidCallback onClose;
  final Function(String) onFilterProperties;
  final BuildContext scaffoldContext;
  final _secureStorage = const FlutterSecureStorage();

  const MenuDrawer({
    super.key,
    required this.onClose,
    required this.onFilterProperties,
    required this.scaffoldContext,
  });

  static const String apiUrl = 'https://houseriteapp-main-backend-production.up.railway.app/api/v1';


  Future<void> _launchUrl(String url, BuildContext context) async {
    // Ensure URL has proper scheme
    if (!url.startsWith('http://') && !url.startsWith('https://')) {
      url = 'https://$url';
    }

    final Uri uri = Uri.parse(url);

    try {
      if (await canLaunchUrl(uri)) {
        await launchUrl(
          uri,
          mode: LaunchMode.externalApplication, // Opens in browser, not in-app
        );
      } else {
        throw 'Could not launch $url';
      }
    } catch (e) {
      // Fallback: Show a dialog with the URL
      if (context.mounted) {
        showDialog(
          context: context,
          builder: (context) => AlertDialog(
            title: const Text('Cannot Open Link'),
            content: const Text('Would you like to copy the link instead?'),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: const Text('Cancel'),
              ),
              TextButton(
                onPressed: () {
                  Clipboard.setData(ClipboardData(text: url));
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Link copied to clipboard')),
                  );
                  Navigator.pop(context);
                },
                child: const Text('Copy Link'),
              ),
            ],
          ),
        );
      }
    }
  }

  void _showContactSupportDialog(BuildContext context) {
    // Capture the parent context before creating the dialog
    final parentContext = context;
    
    showDialog(
      context: context,
      builder: (BuildContext dialogContext) {
        return AlertDialog(
          title: Text(
            'Contact Support',
            style: TextStyle(
              color: Theme.of(dialogContext).colorScheme.primary,
            ),
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'How can we help you?',
                style: TextStyle(
                  color: Theme.of(dialogContext).colorScheme.onSurface,
                ),
              ),
              const SizedBox(height: 16),
              _buildSupportOption(
                dialogContext,
                Icons.report_problem,
                'Report an Issue',
                'Report technical problems or bugs',
                    () {
                  Navigator.pop(dialogContext);
                  _startGeneralSupportConversation('Technical Issue');
                },
              ),
              const SizedBox(height: 12),
              _buildSupportOption(
                dialogContext,
                Icons.help_outline,
                'General Help',
                'Get help with using the app',
                    () {
                  Navigator.pop(dialogContext);
                  _startGeneralSupportConversation('General Help');
                },
              ),
              const SizedBox(height: 12),
              _buildSupportOption(
                dialogContext,
                Icons.feedback,
                'Feedback',
                'Share your suggestions',
                    () {
                  Navigator.pop(dialogContext);
                  _startGeneralSupportConversation('Feedback');
                },
              ),
              const SizedBox(height: 12),
              _buildSupportOption(
                dialogContext,
                Icons.business,
                'Partnership',
                'Business inquiries',
                    () {
                  Navigator.pop(dialogContext);
                  _startGeneralSupportConversation('Partnership');
                },
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.pop(dialogContext);
              },
              child: Text(
                'Cancel',
                style: TextStyle(
                  color: Theme.of(dialogContext).colorScheme.onSurface,
                ),
              ),
            ),
          ],
        );
      },
    );
  }

  Widget _buildSupportOption(
      BuildContext context,
      IconData icon,
      String title,
      String description,
      VoidCallback onTap,
      ) {
    final theme = Theme.of(context);

    return Card(
      elevation: 2,
      child: ListTile(
        leading: Icon(
          icon,
          color: theme.colorScheme.primary,
        ),
        title: Text(
          title,
          style: TextStyle(
            fontWeight: FontWeight.bold,
            color: theme.colorScheme.onSurface,
          ),
        ),
        subtitle: Text(
          description,
          style: TextStyle(
            color: theme.colorScheme.onSurface.withOpacity(0.7),
          ),
        ),
        trailing: Icon(
          Icons.chevron_right,
          color: theme.colorScheme.primary,
        ),
        onTap: onTap,
      ),
    );
  }

  void _startGeneralSupportConversation(String category) async {
    final token = await _secureStorage.read(key: 'auth_token');
    if (token == null) {
      if (scaffoldContext.mounted) {
        ScaffoldMessenger.of(scaffoldContext).showSnackBar(
          const SnackBar(content: Text('Please log in to contact support')),
        );
      }
      return;
    }

    try {
      // Show loading indicator using the correct scaffold context
      if (scaffoldContext.mounted) {
        ScaffoldMessenger.of(scaffoldContext).showSnackBar(
          SnackBar(
            content: Row(
              children: [
                const CircularProgressIndicator(
                  strokeWidth: 2,
                  valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                ),
                const SizedBox(width: 16),
                Text('Starting $category conversation...'),
              ],
            ),
            duration: const Duration(seconds: 3),
          ),
        );
      }

      // Create a unique ID for general support conversations
      final generalSupportId = 'general_support_${category.toLowerCase().replaceAll(' ', '_')}';

      // Check if conversation already exists
      final checkResponse = await http.get(
        Uri.parse('$apiUrl/conversations'),
        headers: {
          'Authorization': 'Bearer $token',
          'Content-Type': 'application/json',
        },
      );

      String? conversationId;

      if (checkResponse.statusCode == 200) {
        final data = jsonDecode(checkResponse.body) as List;
        final conversations = data.cast<Map<String, dynamic>>();
        
        // Find conversation with matching property_id
        final existing = conversations.firstWhere(
          (conv) => conv['property_id'].toString() == generalSupportId,
          orElse: () => <String, dynamic>{},
        );
        
        if (existing.isNotEmpty) {
          conversationId = existing['id'];
        }
      }

      // If no existing conversation, create one
      if (conversationId == null) {
        final createResponse = await http.post(
          Uri.parse('$apiUrl/conversations'),
          headers: {
            'Authorization': 'Bearer $token',
            'Content-Type': 'application/json',
          },
          body: jsonEncode({
            'property_id': generalSupportId,
            'property_title': '$category Support',
            'property_location': 'General Support',
          }),
        );

        if (createResponse.statusCode == 200 || createResponse.statusCode == 201) {
          final data = jsonDecode(createResponse.body);
          conversationId = data['id'];
        } else {
          throw 'Failed to create conversation';
        }
      }

      // Dismiss loading snackbar and navigate to ContactSupportPage
      if (scaffoldContext.mounted) {
        // Don't hide the snackbar - let it display for the full duration
        // Just close the menu
        onClose();
        
        // Wait for snackbar duration to complete before navigating (3 seconds)
        await Future.delayed(const Duration(seconds: 3));
        
        if (scaffoldContext.mounted) {
          Navigator.of(scaffoldContext).push(
            MaterialPageRoute(
              builder: (context) => ContactSupportPage(
                propertyTitle: '$category Support',
                propertyPrice: 'N/A',
                propertyLocation: 'General Support',
                propertyId: generalSupportId,
                conversationId: conversationId,
              ),
            ),
          );
        }
      }

    } catch (e) {
      if (scaffoldContext.mounted) {
        ScaffoldMessenger.of(scaffoldContext).hideCurrentSnackBar();
        ScaffoldMessenger.of(scaffoldContext).showSnackBar(
          SnackBar(content: Text('Error starting conversation: ${e.toString()}')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Container(
      width: MediaQuery.of(context).size.width * 0.7,
      decoration: BoxDecoration(
        color: theme.cardColor,
        borderRadius: const BorderRadius.only(
          topLeft: Radius.circular(20),
          bottomLeft: Radius.circular(20),
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.3),
            blurRadius: 10,
            spreadRadius: 2,
          ),
        ],
      ),
      child: Column(
        children: [
          Container(
            height: 120,
            decoration: BoxDecoration(
              color: theme.colorScheme.primary,
              borderRadius: const BorderRadius.only(
                topLeft: Radius.circular(20),
              ),
            ),
            padding: const EdgeInsets.only(top: 50, left: 20),
            alignment: Alignment.centerLeft,
            child: Text(
              'Menu',
              style: TextStyle(
                color: theme.colorScheme.onPrimary,
                fontSize: 24,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.all(16.0),
              children: [
                _buildMenuSection('General', [
                  _buildMenuItem(
                    Icons.info,
                    'About Us',
                        () {
                      onClose();
                      Navigator.pushNamed(context, '/about');
                    },
                    theme,
                  ),
                  _buildMenuItem(
                    Icons.help,
                    'Contact Support',
                        () {
                      onClose();
                      _showContactSupportDialog(context);
                    },
                    theme,
                  ),
                ], theme),
                const Divider(height: 20),
                _buildMenuSection('Legal', [
                  _buildMenuItem(
                    Icons.description,
                    'Terms of Service',
                        () {
                      onClose();
                      Navigator.pushNamed(context, '/termsOfService');
                    },
                    theme,
                  ),
                  _buildMenuItem(
                    Icons.privacy_tip,
                    'Privacy Policy',
                        () {
                      onClose();
                      Navigator.pushNamed(context, '/privacyPolicy');
                    },
                    theme,
                  ),
                ], theme),
                const Divider(height: 20),
                _buildMenuSection('Careers', [
                  _buildMenuItem(
                    Icons.work,
                    'Join Our Team',
                        () {
                      onClose();
                      Navigator.pushNamed(context, '/careers');
                    },
                    theme,
                  ),
                  _buildMenuItem(
                    Icons.school,
                    'Internship Programs',
                        () {
                      onClose();
                      Navigator.pushNamed(context, '/careers2');
                    },
                    theme,
                  ),
                ], theme),
                const Divider(height: 20),
                _buildMenuSection('Social Media', [
                  _buildMenuItem(Icons.camera_alt, 'Instagram', () async {
                    onClose();
                    await _launchUrl('https://www.instagram.com/houserite1/', context);
                  }, theme),
                  _buildMenuItem(Icons.facebook, 'Facebook', () async {
                    onClose();
                    await _launchUrl(
                        'https://www.facebook.com/profile.php?id=61576469667119', context);
                  }, theme),
                  _buildMenuItem(Icons.cancel, 'X', () async {
                    onClose();
                    await _launchUrl('https://x.com/Houserites', context);
                  }, theme),
                  _buildMenuItem(
                    Icons.music_note,
                    'TikTok',
                        () async {
                      onClose();
                      await _launchUrl('https://www.tiktok.com/@houserite', context);
                    },
                    theme,
                  ),
                ], theme),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMenuSection(String title, List<Widget> children, ThemeData theme) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 8.0),
          child: Text(
            title,
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: theme.colorScheme.primary,
            ),
          ),
        ),
        ...children,
      ],
    );
  }

  Widget _buildMenuItem(IconData icon, String title, VoidCallback onTap, ThemeData theme) {
    return ListTile(
      leading: Icon(
        icon,
        color: theme.colorScheme.primary,
      ),
      title: Text(
        title,
        style: TextStyle(
          color: theme.colorScheme.onSurface,
        ),
      ),
      trailing: Icon(
        Icons.chevron_right,
        color: theme.colorScheme.primary,
      ),
      onTap: onTap,
    );
  }
}