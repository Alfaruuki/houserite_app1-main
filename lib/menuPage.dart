import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:provider/provider.dart';
import 'package:houseriteapp/ThemeProvider.dart';
import 'package:houseriteapp/ContactSupportPage.dart';
import 'package:houseriteapp/Service/conversation_service.dart';
import 'package:houseriteapp/supabase_client.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';


class MenuDrawer extends StatelessWidget {
  final VoidCallback onClose;
  final Function(String) onFilterProperties;

  const MenuDrawer({
    super.key,
    required this.onClose,
    required this.onFilterProperties,
  });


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
    showDialog(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          title: Text(
            'Contact Support',
            style: TextStyle(
              color: Theme.of(context).colorScheme.primary,
            ),
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'How can we help you?',
                style: TextStyle(
                  color: Theme.of(context).colorScheme.onSurface,
                ),
              ),
              const SizedBox(height: 16),
              _buildSupportOption(
                context,
                Icons.report_problem,
                'Report an Issue',
                'Report technical problems or bugs',
                    () {
                  Navigator.pop(context);
                  _startGeneralSupportConversation(context, 'Technical Issue');
                },
              ),
              const SizedBox(height: 12),
              _buildSupportOption(
                context,
                Icons.help_outline,
                'General Help',
                'Get help with using the app',
                    () {
                  Navigator.pop(context);
                  _startGeneralSupportConversation(context, 'General Help');
                },
              ),
              const SizedBox(height: 12),
              _buildSupportOption(
                context,
                Icons.feedback,
                'Feedback',
                'Share your suggestions',
                    () {
                  Navigator.pop(context);
                  _startGeneralSupportConversation(context, 'Feedback');
                },
              ),
              const SizedBox(height: 12),
              _buildSupportOption(
                context,
                Icons.business,
                'Partnership',
                'Business inquiries',
                    () {
                  Navigator.pop(context);
                  _startGeneralSupportConversation(context, 'Partnership');
                },
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.pop(context);
              },
              child: Text(
                'Cancel',
                style: TextStyle(
                  color: Theme.of(context).colorScheme.onSurface,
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

  void _startGeneralSupportConversation(BuildContext context, String category) async {
    final user = supabase.auth.currentUser;
    if (user == null) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Please log in to contact support')),
        );
      }
      return;
    }

    try {
      // Close the menu first
      onClose();

      // Show loading indicator on the homepage context
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Row(
              children: [
                const CircularProgressIndicator(
                  strokeWidth: 2,
                  valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                ),
                const SizedBox(width: 16),
                Text('Starting $category conversation... Continue from Messages....'),
              ],
            ),
            duration: const Duration(seconds: 5),
          ),
        );
      }

      // Get user profile
      String userName = 'User';
      try {
        final userProfile = await supabase
            .from('users')
            .select()
            .eq('uid', user.id)
            .maybeSingle();

        if (userProfile != null && userProfile['first_name'] != null) {
          userName = userProfile['first_name'];
        }
      } catch (e) {
        print('Error fetching user profile: $e');
      }

      // Create a unique ID for general support conversations
      final generalSupportId = 'general_support_${user.id}_${category.toLowerCase().replaceAll(' ', '_')}';

      // Check if conversation already exists
      final existingConversations = await supabase
          .from('conversations')
          .select()
          .eq('user_id', user.id)
          .eq('property_id', generalSupportId)
          .order('last_message_time', ascending: false);

      String conversationId;

      if (existingConversations.isNotEmpty) {
        conversationId = existingConversations.first['id'];
      } else {
        // Create new general support conversation
        conversationId = await ConversationService.createNewConversation(
          propertyId: generalSupportId,
          propertyTitle: '$category Support',
          propertyPrice: 'N/A',
          propertyLocation: 'General Support',
          userId: user.id,
          userName: userName,
          userEmail: user.email ?? '',
          initialMessage: 'Hello! Thanks for contacting support regarding $category. How can I help you today?',
        );
      }

      // Dismiss loading snackbar and navigate to ContactSupportPage
      if (context.mounted) {
        ScaffoldMessenger.of(context).hideCurrentSnackBar();

        // Use Navigator.of with a specific context to ensure proper navigation
        Navigator.of(context).push(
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

    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).hideCurrentSnackBar();
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error starting conversation: ${e.toString()}')),
        );
      }
    }
  }

  void _filterProperties(BuildContext context, String type) {
    onClose();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Filtering by: $type'),
        duration: const Duration(seconds: 1),
      ),
    );

    Future.delayed(const Duration(milliseconds: 1500), () {
      onFilterProperties(type);
    });
  }

  @override
  Widget build(BuildContext context) {
    final themeProvider = Provider.of<ThemeProvider>(context);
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