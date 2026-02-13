import 'package:flutter/material.dart';
import 'package:houseriteapp/supabase_client.dart';
import 'package:houseriteapp/Service/propertyService.dart';
import 'package:intl/intl.dart';

class AdminDashboard extends StatefulWidget {
  const AdminDashboard({super.key});

  @override
  State<AdminDashboard> createState() => _AdminDashboardState();
}

class _AdminDashboardState extends State<AdminDashboard> {
  final PropertyService _propertyService = PropertyService();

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
      await supabase.auth.signOut();
      Navigator.pushNamedAndRemoveUntil(
        context,
        '/login',
            (route) => false,
      );
    } else if (result == 'switch') {
      Navigator.pushNamedAndRemoveUntil(
        context,
        '/home',
            (route) => false,
      );
    }
  }

  // Method to count unread conversations for admin
  Stream<int> getUnreadConversationsCount() {
    return supabase
        .from('conversations')
        .stream(primaryKey: ['id'])
        .map((conversations) {
      int unreadCount = 0;
      for (var conversation in conversations) {
        // Check if there are unread user messages (non-admin messages)
        final messages = List<Map<String, dynamic>>.from(conversation['messages'] ?? []);
        final hasUnreadUserMessages = messages.any((message) =>
        message['is_admin'] == false &&
            message['is_read'] != true);

        if (hasUnreadUserMessages || conversation['is_read'] == false) {
          unreadCount++;
        }
      }
      return unreadCount;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Admin Dashboard'),
        automaticallyImplyLeading: false,
      ),
      body: GridView.count(
        crossAxisCount: 2,
        padding: const EdgeInsets.all(16),
        childAspectRatio: 1.2,
        children: [
          // Conversations item with unread count
          StreamBuilder<int>(
            stream: getUnreadConversationsCount(),
            builder: (context, snapshot) {
              final unreadCount = snapshot.hasData ? snapshot.data! : 0;
              return _buildDashboardItem(
                context,
                icon: Icons.chat,
                label: 'Conversations',
                badgeCount: unreadCount,
                route: '/admin/conversations',
              );
            },
          ),
          _buildDashboardItem(
            context,
            icon: Icons.home,
            label: 'Properties',
            route: '/admin/properties',
          ),
          _buildDashboardItem(
            context,
            icon: Icons.people,
            label: 'Users',
            route: '/admin/users',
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
          StreamBuilder(
            stream: supabase
                .from('properties')
                .stream(primaryKey: ['uid'])
                .eq('status', 'pending'),
            builder: (context, snapshot) {
              final pendingCount = snapshot.hasData ? snapshot.data!.length : 0;
              return _buildDashboardItem(
                context,
                icon: Icons.approval,
                label: 'Pending Approvals',
                badgeCount: pendingCount,
                onTap: () => _showApprovalDialog(context),
              );
            },
          ),
          _buildDashboardItem(
            context,
            icon: Icons.settings,
            label: 'Settings',
            route: '/admin/settings',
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

  Future<void> _showApprovalDialog(BuildContext context) async {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Pending Approvals'),
        content: SizedBox(
          width: double.maxFinite,
          child: StreamBuilder(
            stream: supabase
                .from('properties')
                .stream(primaryKey: ['uid'])
                .eq('status', 'pending')
                .order('created_at', ascending: false), // FIXED: Use created_at instead of timestamp
            builder: (context, snapshot) {
              if (snapshot.hasError) {
                return Center(
                  child: Column(
                    children: [
                      Icon(Icons.error, color: Colors.red, size: 48),
                      SizedBox(height: 16),
                      Text('Error: ${snapshot.error}'),
                      SizedBox(height: 16),
                      ElevatedButton(
                        onPressed: () => Navigator.pop(context),
                        child: Text('Close'),
                      ),
                    ],
                  ),
                );
              }

              if (!snapshot.hasData) {
                return const Center(child: CircularProgressIndicator());
              }

              final pendingProperties = snapshot.data!;

              if (pendingProperties.isEmpty) {
                return Center(
                  child: Column(
                    children: [
                      Icon(Icons.check_circle, color: Colors.green, size: 48),
                      SizedBox(height: 16),
                      Text('No pending approvals'),
                      SizedBox(height: 8),
                      Text('All properties have been reviewed',
                          style: TextStyle(color: Colors.grey)),
                    ],
                  ),
                );
              }

              return ListView.builder(
                shrinkWrap: true,
                itemCount: pendingProperties.length,
                itemBuilder: (context, index) {
                  final property = pendingProperties[index];
                  return _buildPropertyApprovalCard(
                    context,
                    property: property,
                    propertyId: property['uid'],
                  );
                },
              );
            },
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

  Widget _buildPropertyApprovalCard(
      BuildContext context, {
        required Map<String, dynamic> property,
        required String propertyId,
      }) {
    // FIXED: Use correct field names from your schema
    final imageUrls = (property['image_urls'] as List<dynamic>?)?.cast<String>() ?? [];
    final sellerInfo = property['sellerInfo'] ?? {}; // JSONB field
    final price = property['price'] ?? 0;

    return Card(
      margin: EdgeInsets.all(8),
      child: Padding(
        padding: EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Property Image
            if (imageUrls.isNotEmpty)
              SizedBox(
                height: 180,
                width: double.infinity,
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: Image.network(
                    imageUrls[0],
                    fit: BoxFit.cover,
                    errorBuilder: (context, error, stackTrace) => Container(
                      color: Colors.grey[200],
                      child: Icon(Icons.broken_image, size: 50),
                    ),
                    loadingBuilder: (context, child, loadingProgress) {
                      if (loadingProgress == null) return child;
                      return Center(child: CircularProgressIndicator());
                    },
                  ),
                ),
              )
            else
              Container(
                height: 180,
                color: Colors.grey[200],
                child: Center(child: Icon(Icons.home, size: 50)),
              ),

            const SizedBox(height: 12),

            // Property Details
            Text(
              property['title'] ?? 'No Title',
              style: TextStyle(
                fontWeight: FontWeight.bold,
                fontSize: 16,
              ),
            ),

            const SizedBox(height: 8),

            Text(
              'Price: ₦${NumberFormat('#,##0').format(price)}',
              style: TextStyle(fontWeight: FontWeight.w600),
            ),

            Text('Location: ${property['location'] ?? 'N/A'}'),
            Text('${property['bedrooms'] ?? 'N/A'} beds • ${property['bathrooms'] ?? 'N/A'} baths'),
            Text('Type: ${property['listingType'] ?? 'N/A'}'),

            // Seller Information
            if (sellerInfo is Map && sellerInfo.isNotEmpty)
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SizedBox(height: 8),
                  Text(
                    'Seller: ${sellerInfo['userName'] ?? sellerInfo['userEmail'] ?? 'N/A'}',
                    style: TextStyle(fontSize: 12, color: Colors.grey),
                  ),
                ],
              ),

            const SizedBox(height: 12),

            // Approval Actions
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                OutlinedButton(
                  style: OutlinedButton.styleFrom(
                    side: BorderSide(color: Colors.red.shade300),
                  ),
                  onPressed: () async {
                    final confirm = await showDialog<bool>(
                      context: context,
                      builder: (context) => AlertDialog(
                        title: const Text('Reject Listing'),
                        content: const Text('Are you sure you want to reject this listing?'),
                        actions: [
                          TextButton(
                            onPressed: () => Navigator.pop(context, false),
                            child: const Text('Cancel'),
                          ),
                          TextButton(
                            onPressed: () => Navigator.pop(context, true),
                            child: const Text('Reject', style: TextStyle(color: Colors.red)),
                          ),
                        ],
                      ),
                    );

                    if (confirm == true) {
                      try {
                        await _rejectProperty(propertyId);
                        if (context.mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(content: Text('Listing rejected')),
                          );
                          Navigator.pop(context); // Close the dialog
                        }
                      } catch (e) {
                        if (context.mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(content: Text('Error rejecting: $e')),
                          );
                        }
                      }
                    }
                  },
                  child: const Text('Reject'),
                ),
                const SizedBox(width: 8),
                ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.green,
                    foregroundColor: Colors.white,
                  ),
                  onPressed: () async {
                    try {
                      await _approveProperty(propertyId, property);
                      if (context.mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(content: Text('Listing approved')),
                        );
                        Navigator.pop(context); // Close the dialog
                      }
                    } catch (e) {
                      if (context.mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(content: Text('Error approving: $e')),
                        );
                      }
                    }
                  },
                  child: const Text('Approve'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _approveProperty(
      String propertyId,
      Map<String, dynamic> propertyData,
      ) async {
    await supabase.from('properties').update({
      'status': 'approved',
      'approved_at': DateTime.now().toIso8601String(),
    }).eq('uid', propertyId);
  }

  Future<void> _rejectProperty(String propertyId) async {
    await supabase.from('properties').update({
      'status': 'rejected',
      'admin_notes': 'Rejected by admin',
    }).eq('uid', propertyId);
  }
}