import 'package:flutter/material.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:intl/intl.dart';
import 'package:houseriteapp/Service/api_service.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

class AdminPropertiesPage extends StatefulWidget {
  const AdminPropertiesPage({super.key});

  @override
  State<AdminPropertiesPage> createState() => _AdminPropertiesPageState();
}

class _AdminPropertiesPageState extends State<AdminPropertiesPage> {
  final TextEditingController _searchController = TextEditingController();
  String _searchQuery = '';
  String _statusFilter = 'all';
  String _typeFilter = 'all';
  bool _isLoading = true;
  String? _token;
  List<Map<String, dynamic>> _properties = [];
  List<Map<String, dynamic>> _filteredProperties = [];

  @override
  void initState() {
    super.initState();
    _loadToken();
    _searchController.addListener(() {
      setState(() {
        _searchQuery = _searchController.text;
        _filterProperties();
      });
    });
  }

  Future<void> _loadToken() async {
    _token = await const FlutterSecureStorage().read(key: 'auth_token');
    if (_token != null) {
      await _loadProperties();
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Authentication token not found')),
      );
    }
  }

  Future<void> _loadProperties() async {
    if (_token == null) return;
    
    try {
      setState(() => _isLoading = true);
      debugPrint('🔄 Loading properties for admin...');

      // Fetch all properties (admin endpoint - will return all regardless of status)
      final response = await ApiService.getProperties(
        token: _token,
        limit: 100,
      );

      debugPrint('✅ Loaded ${response.length} properties');
      debugPrint('📊 Property statuses: ${response.map((p) => p['status']).toSet()}');

      setState(() {
        _properties = response;
        _filteredProperties = _properties;
        _isLoading = false;
      });
      
      _filterProperties();
    } catch (e) {
      debugPrint('❌ Error loading properties: $e');
      setState(() => _isLoading = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Failed to load properties: $e')),
      );
    }
  }

  void _filterProperties() {
    List<Map<String, dynamic>> filtered = _properties;

    // Apply status filter
    if (_statusFilter != 'all') {
      filtered = filtered.where((property) {
        return property['status'] == _statusFilter;
      }).toList();
    }

    // Apply type filter
    if (_typeFilter != 'all') {
      filtered = filtered.where((property) {
        return (property['listing_type'] ?? property['listingType']) == _typeFilter;
      }).toList();
    }

    // Apply search filter
    if (_searchQuery.isNotEmpty) {
      final query = _searchQuery.toLowerCase();
      filtered = filtered.where((property) {
        final title = property['title']?.toString().toLowerCase() ?? '';
        final description = property['description']?.toString().toLowerCase() ?? '';
        final location = property['location']?.toString().toLowerCase() ?? '';
        final price = property['price']?.toString().toLowerCase() ?? '';
        final listingType = (property['listing_type'] ?? property['listingType'] ?? '')?.toString().toLowerCase() ?? '';

        return title.contains(query) ||
            description.contains(query) ||
            location.contains(query) ||
            price.contains(query) ||
            listingType.contains(query);
      }).toList();
    }

    setState(() => _filteredProperties = filtered);
  }

  Future<void> _updatePropertyStatus(String propertyId, String status, {String? reason}) async {
    if (_token == null) return;
    
    try {
      if (status == 'approved') {
        debugPrint('🔄 Approving property: $propertyId');
        final result = await ApiService.approveProperty(
          propertyId: propertyId,
          token: _token!,
        );
        debugPrint('✅ Approval result: $result');
        
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Property approved successfully')),
        );
      } else if (status == 'rejected') {
        debugPrint('🔄 Rejecting property: $propertyId');
        final result = await ApiService.rejectProperty(
          propertyId: propertyId,
          reason: reason,
          token: _token!,
        );
        debugPrint('✅ Rejection result: $result');
        
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Property rejected successfully')),
        );
      }

      // Reload properties to reflect the change
      debugPrint('🔄 Reloading properties after status update');
      await _loadProperties();
      debugPrint('✅ Properties reloaded');
    } catch (e) {
      debugPrint('❌ Error updating property status: $e');
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Failed to update property: $e')),
      );
    }
  }

  Future<void> _showRejectionDialog(String propertyId, String title) async {
    final reasonController = TextEditingController();

    await showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Reject Property'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Reason for rejecting "$title"?'),
            const SizedBox(height: 12),
            TextField(
              controller: reasonController,
              decoration: const InputDecoration(
                hintText: 'Enter reason for rejection',
                border: OutlineInputBorder(),
              ),
              maxLines: 3,
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () {
              if (reasonController.text.isNotEmpty) {
                _updatePropertyStatus(propertyId, 'rejected', reason: reasonController.text);
                Navigator.pop(context);
              }
            },
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            child: const Text('Reject Property'),
          ),
        ],
      ),
    );
  }

  Future<void> _showPropertyDetails(Map<String, dynamic> property) async {
    final imageUrls = (property['image_urls'] as List<dynamic>?)
        ?.cast<String>()
        .map((url) => url.replaceAll(RegExp(r'\s+'), '')) // Remove ALL whitespace including newlines
        .where((url) => url.isNotEmpty) // Filter out empty strings
        .toList() ?? [];
    final status = property['status']?.toString() ?? 'unknown';

    await showDialog(
      context: context,
      builder: (context) => Dialog(
        insetPadding: const EdgeInsets.all(20),
        child: ConstrainedBox(
          constraints: BoxConstraints(
            maxWidth: MediaQuery.of(context).size.width * 0.9,
            maxHeight: MediaQuery.of(context).size.height * 0.9,
          ),
          child: Column(
            children: [
              AppBar(
                title: Text(property['title'] ?? 'Property Details'),
                backgroundColor: _getStatusColor(status),
                foregroundColor: Colors.white,
                actions: [
                  IconButton(
                    icon: const Icon(Icons.close),
                    onPressed: () => Navigator.pop(context),
                  ),
                ],
              ),
              Expanded(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(16.0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Image Gallery
                      if (imageUrls.isNotEmpty)
                        SizedBox(
                          height: 200,
                          child: ListView.builder(
                            scrollDirection: Axis.horizontal,
                            itemCount: imageUrls.length,
                            itemBuilder: (context, index) {
                              return Container(
                                width: 300,
                                margin: const EdgeInsets.only(right: 8.0),
                                child: ClipRRect(
                                  borderRadius: BorderRadius.circular(12),
                                  child: CachedNetworkImage(
                                    imageUrl: imageUrls[index],
                                    fit: BoxFit.cover,
                                    placeholder: (context, url) => Container(
                                      color: Colors.grey[200],
                                      child: const Center(child: CircularProgressIndicator()),
                                    ),
                                    errorWidget: (context, url, error) => Container(
                                      color: Colors.grey[200],
                                      child: const Icon(Icons.broken_image, size: 50),
                                    ),
                                  ),
                                ),
                              );
                            },
                          ),
                        ),
                      const SizedBox(height: 20),

                      // Status and Actions
                      Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                            decoration: BoxDecoration(
                              color: _getStatusColor(status),
                              borderRadius: BorderRadius.circular(20),
                            ),
                            child: Text(
                              status.toUpperCase(),
                              style: const TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.bold,
                                fontSize: 12,
                              ),
                            ),
                          ),
                          const Spacer(),
                          if (status == 'pending')
                            Row(
                              children: [
                                IconButton(
                                  icon: const Icon(Icons.check, color: Colors.green),
                                  onPressed: () => _updatePropertyStatus(property['id'].toString(), 'approved'),
                                  tooltip: 'Approve',
                                ),
                                IconButton(
                                  icon: const Icon(Icons.close, color: Colors.red),
                                  onPressed: () => _showRejectionDialog(property['id'].toString(), property['title']),
                                  tooltip: 'Reject',
                                ),
                              ],
                            ),
                          if (status == 'approved')
                            IconButton(
                              icon: const Icon(Icons.attach_money, color: Colors.purple),
                              onPressed: () => _markAsSold(property['id'].toString()),
                              tooltip: 'Mark as Sold',
                            ),
                          // Add this for reactivating rejected properties:
                          if (status == 'rejected' || status == 'inactive')
                            IconButton(
                              icon: const Icon(Icons.refresh, color: Colors.blue),
                              onPressed: () => _reactivateProperty(property['id'].toString()),
                              tooltip: 'Reactivate',
                            ),
                        ],
                      ),
                      const SizedBox(height: 20),

                      // Property Details
                      const Text(
                        'Property Details',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 12),
                      GridView.count(
                        crossAxisCount: 2,
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        childAspectRatio: 3,
                        crossAxisSpacing: 10,
                        mainAxisSpacing: 10,
                        children: [
                          _buildDetailItem('Price', property['price'] != null
                              ? '₦${NumberFormat('#,##0').format(property['price'])}'
                              : 'Not specified'),
                          _buildDetailItem('Property ID', property['id']?.toString() ?? 'N/A'),
                          _buildDetailItem('Location', property['location'] ?? 'Not specified'),
                          _buildDetailItem('Listing Type', property['listingType'] ?? 'Not specified'),
                          _buildDetailItem('Bedrooms', property['bedrooms']?.toString() ?? 'Not specified'),
                          _buildDetailItem('Bathrooms', property['bathrooms']?.toString() ?? 'Not specified'),
                          if (property['square_feet'] != null)
                            _buildDetailItem('Area', '${property['square_feet']} sq ft'),
                          if (property['year_built'] != null)
                            _buildDetailItem('Year Built', property['year_built'].toString()),
                        ],
                      ),
                      const SizedBox(height: 20),

                      // Description
                      if (property['description'] != null && property['description'].toString().isNotEmpty)
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'Description',
                              style: TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            const SizedBox(height: 8),
                            Text(property['description']),
                            const SizedBox(height: 20),
                          ],
                        ),

                      // Amenities
                      if (property['amenities'] != null && property['amenities'] is List && (property['amenities'] as List).isNotEmpty)
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'Amenities',
                              style: TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            const SizedBox(height: 8),
                            Wrap(
                              spacing: 8,
                              runSpacing: 8,
                              children: (property['amenities'] as List).map<Widget>((amenity) {
                                return Chip(
                                  label: Text(amenity.toString()),
                                  backgroundColor: Colors.blue[50],
                                );
                              }).toList(),
                            ),
                            const SizedBox(height: 20),
                          ],
                        ),

                      // Timestamps
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Timestamps',
                            style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          const SizedBox(height: 8),
                          if (property['created_at'] != null)
                            _buildDetailItem(
                                'Created',
                                DateFormat.yMMMd().add_jm().format(
                                    DateTime.parse(property['created_at']).toLocal()
                                )
                            ),
                          if (property['approved_at'] != null)
                            _buildDetailItem(
                                'Approved',
                                DateFormat.yMMMd().add_jm().format(
                                    DateTime.parse(property['approved_at']).toLocal()
                                )
                            ),
                          if (property['updated_at'] != null)
                            _buildDetailItem(
                                'Last Updated',
                                DateFormat.yMMMd().add_jm().format(
                                    DateTime.parse(property['updated_at']).toLocal()
                                )
                            ),
                        ],
                      ),
                      const SizedBox(height: 20),

                      // Admin Notes (if any)
                      if (property['admin_notes'] != null && property['admin_notes'].toString().isNotEmpty)
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'Admin Notes',
                              style: TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.bold,
                                color: Colors.red,
                              ),
                            ),
                            const SizedBox(height: 8),
                            Container(
                              padding: const EdgeInsets.all(12),
                              decoration: BoxDecoration(
                                color: Colors.red[50],
                                borderRadius: BorderRadius.circular(8),
                                border: Border.all(color: Colors.red[100]!),
                              ),
                              child: Text(property['admin_notes']),
                            ),
                          ],
                        ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildDetailItem(String label, String value) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(
            fontSize: 12,
            color: Colors.grey,
            fontWeight: FontWeight.w500,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          value,
          style: const TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    );
  }

  Future<void> _confirmDeleteProperty(Map<String, dynamic> property) async {
    final result = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete Property'),
        content: Text(
          'Are you sure you want to delete "${property['title']}"? '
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
      await _deleteProperty(property);
    }
  }

  Future<void> _deleteProperty(Map<String, dynamic> property) async {
    if (_token == null) return;
    
    try {
      final propertyId = property['id'].toString();
      await ApiService.deleteProperty(
        propertyId: propertyId,
        token: _token!,
      );

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Property "${property['title']}" deleted')),
      );

      // Reload the properties list
      await _loadProperties();
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Failed to delete property: $e')),
      );
    }
  }

  Future<void> _markAsSold(String propertyId) async {
    if (_token == null) return;
    
    try {
      // Call the update property endpoint with sold status
      // This will need to be implemented in the backend
      await ApiService.updateProperty(
        propertyId: propertyId,
        propertyUpdate: {
          'status': 'sold',
          'sold_at': DateTime.now().toIso8601String(),
        },
        token: _token!,
      );

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Property marked as sold')),
      );

      // Reload properties to reflect the change
      await _loadProperties();
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Failed to mark property as sold: $e')),
      );
    }
  }

  Future<void> _confirmMarkAsSold(Map<String, dynamic> property) async {
    final result = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Mark as Sold'),
        content: Text(
          'Are you sure you want to mark "${property['title']}" as sold? '
              'This will move it to the sold properties list.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Mark as Sold', style: TextStyle(color: Colors.purple)),
          ),
        ],
      ),
    );

    if (result == true) {
      await _markAsSold(property['id'].toString());
    }
  }

  Future<void> _reactivateProperty(String propertyId) async {
    if (_token == null) return;
    
    try {
      // Call the update property endpoint to change status back to approved
      await ApiService.updateProperty(
        propertyId: propertyId,
        propertyUpdate: {
          'status': 'approved',
          'admin_notes': null,
        },
        token: _token!,
      );

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Property reactivated successfully')),
      );

      // Reload properties to reflect the change
      await _loadProperties();
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Failed to reactivate property: $e')),
      );
    }
  }

  Future<void> _confirmReactivateProperty(Map<String, dynamic> property) async {
    final result = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Reactivate Property'),
        content: Text(
          'Are you sure you want to reactivate "${property['title']}"? '
              'This will make it visible on the homepage again.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Reactivate', style: TextStyle(color: Colors.blue)),
          ),
        ],
      ),
    );

    if (result == true) {
      await _reactivateProperty(property['id'].toString());
    }
  }

  Color _getStatusColor(String status) {
    switch (status) {
      case 'pending':
        return Colors.orange;
      case 'approved':
        return Colors.green;
      case 'rejected':
        return Colors.red;
      case 'sold':
        return Colors.purple; // Using purple for sold status
      case 'inactive': // Add this if you have an inactive status
        return Colors.grey;
      default:
        return Colors.grey;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Property Management'),
        backgroundColor: Colors.blue[700],
        foregroundColor: Colors.white,
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: _loadProperties,
            tooltip: 'Refresh',
          ),
        ],
      ),
      body: Column(
        children: [
          // Search and Filter Section
          Container(
            padding: const EdgeInsets.all(16),
            color: Colors.grey[50],
            child: Column(
              children: [
                // Search Bar
                TextField(
                  controller: _searchController,
                  decoration: InputDecoration(
                    hintText: 'Search properties...',
                    prefixIcon: const Icon(Icons.search),
                    filled: true,
                    fillColor: Colors.white,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: BorderSide.none,
                    ),
                    contentPadding: const EdgeInsets.symmetric(vertical: 0, horizontal: 16),
                  ),
                ),
                const SizedBox(height: 16),

                // Filter Chips
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Filter by Status:',
                      style: TextStyle(fontWeight: FontWeight.w500),
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        _buildFilterChip('All', _statusFilter == 'all', () {
                          setState(() {
                            _statusFilter = 'all';
                            _filterProperties();
                          });
                        }),
                        _buildStatusChip('Pending', 'pending'),
                        _buildStatusChip('Approved', 'approved'),
                        _buildStatusChip('Rejected', 'rejected'),
                        _buildStatusChip('Sold', 'sold'), // ADD THIS LINE
                      ],
                    ),
                    const SizedBox(height: 16),

                    const Text(
                      'Filter by Type:',
                      style: TextStyle(fontWeight: FontWeight.w500),
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        _buildFilterChip('All', _typeFilter == 'all', () {
                          setState(() {
                            _typeFilter = 'all';
                            _filterProperties();
                          });
                        }),
                        _buildTypeChip('Sale', 'sale'),
                        _buildTypeChip('Rent', 'rent'),
                        _buildTypeChip('Presale', 'Presale'),
                      ],
                    ),
                  ],
                ),
              ],
            ),
          ),

          // Results Counter
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            color: Colors.grey[100],
            child: Row(
              children: [
                Text(
                  '${_filteredProperties.length} property(ies) found',
                  style: const TextStyle(
                    fontWeight: FontWeight.w500,
                    color: Colors.grey,
                  ),
                ),
              ],
            ),
          ),

          // Properties List
          Expanded(
            child: _isLoading
                ? const Center(child: CircularProgressIndicator())
                : _filteredProperties.isEmpty
                ? Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(Icons.home_work_outlined, size: 64, color: Colors.grey),
                  const SizedBox(height: 16),
                  Text(
                    _searchQuery.isEmpty && _statusFilter == 'all' && _typeFilter == 'all'
                        ? 'No properties found'
                        : 'No properties matching your criteria',
                    style: const TextStyle(fontSize: 18, color: Colors.grey),
                  ),
                  if (_searchQuery.isNotEmpty || _statusFilter != 'all' || _typeFilter != 'all')
                    TextButton(
                      onPressed: () {
                        _searchController.clear();
                        setState(() {
                          _searchQuery = '';
                          _statusFilter = 'all';
                          _typeFilter = 'all';
                          _filterProperties();
                        });
                      },
                      child: const Text('Clear all filters'),
                    ),
                ],
              ),
            )
                : ListView.builder(
              itemCount: _filteredProperties.length,
              itemBuilder: (context, index) {
                final property = _filteredProperties[index];
                return _buildPropertyCard(property);
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFilterChip(String label, bool selected, VoidCallback onSelected) {
    return FilterChip(
      label: Text(label),
      selected: selected,
      onSelected: (_) => onSelected(),
      backgroundColor: Colors.grey[200],
      selectedColor: Colors.blue[100],
      checkmarkColor: Colors.blue,
      labelStyle: TextStyle(
        color: selected ? Colors.blue[800] : Colors.grey[700],
        fontWeight: selected ? FontWeight.bold : FontWeight.normal,
      ),
    );
  }

  Widget _buildStatusChip(String label, String value) {
    return _buildFilterChip(label, _statusFilter == value, () {
      setState(() {
        _statusFilter = value;
        _filterProperties();
      });
    });
  }

  Widget _buildTypeChip(String label, String value) {
    return _buildFilterChip(label, _typeFilter == value, () {
      setState(() {
        _typeFilter = value;
        _filterProperties();
      });
    });
  }

  Widget _buildPropertyCard(Map<String, dynamic> property) {
    final imageUrls = (property['image_urls'] as List<dynamic>?)
        ?.cast<String>()
        .map((url) => url.replaceAll(RegExp(r'\s+'), '')) // Remove ALL whitespace including newlines
        .where((url) => url.isNotEmpty) // Filter out empty strings
        .toList() ?? [];
    final imageUrl = imageUrls.isNotEmpty ? imageUrls[0] : null;
    final status = property['status']?.toString() ?? 'unknown';
    final isPending = status == 'pending';

    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: InkWell(
        onTap: () => _showPropertyDetails(property),
        borderRadius: BorderRadius.circular(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Property Image with Status Badge
            Stack(
              children: [
                if (imageUrl != null)
                  ClipRRect(
                    borderRadius: const BorderRadius.vertical(top: Radius.circular(12)),
                    child: CachedNetworkImage(
                      imageUrl: imageUrl,
                      height: 180,
                      width: double.infinity,
                      fit: BoxFit.cover,
                      placeholder: (context, url) => Container(
                        color: Colors.grey[200],
                        child: const Center(child: CircularProgressIndicator()),
                      ),
                      errorWidget: (context, url, error) => Container(
                        color: Colors.grey[200],
                        height: 180,
                        child: const Icon(Icons.home, size: 50, color: Colors.grey),
                      ),
                    ),
                  )
                else
                  Container(
                    height: 180,
                    color: Colors.grey[200],
                    child: const Center(
                      child: Icon(Icons.home, size: 50, color: Colors.grey),
                    ),
                  ),

                // Status Badge
                Positioned(
                  top: 12,
                  left: 12,
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                    decoration: BoxDecoration(
                      color: _getStatusColor(status),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      status.toUpperCase(),
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ),
              ],
            ),

            // Property Details
            Padding(
              padding: const EdgeInsets.all(16.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Title and Price
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: Text(
                          property['title'] ?? 'Untitled Property',
                          style: const TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                          ),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      if (property['price'] != null)
                        Text(
                          '₦${NumberFormat('#,##0').format(property['price'])}',
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w600,
                            color: Colors.blue,
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 8),

                  // Location
                  if (property['location'] != null)
                    Row(
                      children: [
                        const Icon(Icons.location_on, size: 16, color: Colors.grey),
                        const SizedBox(width: 4),
                        Expanded(
                          child: Text(
                            property['location'],
                            style: const TextStyle(color: Colors.grey),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                    ),
                  const SizedBox(height: 12),

                  // Property Features
                  Wrap(
                    spacing: 16,
                    runSpacing: 8,
                    children: [
                      if (property['bedrooms'] != null)
                        _buildFeatureItem(Icons.bed, '${property['bedrooms']} beds'),
                      if (property['bathrooms'] != null)
                        _buildFeatureItem(Icons.bathtub, '${property['bathrooms']} baths'),
                      if (property['square_feet'] != null)
                        _buildFeatureItem(Icons.aspect_ratio, '${property['square_feet']} sq ft'),
                      if (property['listingType'] != null)
                        Chip(
                          label: Text(
                            property['listingType'].toString().toUpperCase(),
                            style: const TextStyle(fontSize: 11),
                          ),
                          backgroundColor: Colors.blue[50],
                          visualDensity: VisualDensity.compact,
                        ),
                    ],
                  ),
                  const SizedBox(height: 12),

                  // Video Preview Section (if video exists)
                  if (property['video_url'] != null && (property['video_url'] as String).isNotEmpty)
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          '🎬 3D Tour Video',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: Colors.green,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Container(
                          height: 150,
                          decoration: BoxDecoration(
                            color: Colors.grey[800],
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Stack(
                            alignment: Alignment.center,
                            children: [
                              Container(
                                color: Colors.grey[900],
                                child: const Center(
                                  child: Icon(
                                    Icons.play_circle_filled,
                                    size: 64,
                                    color: Colors.white,
                                  ),
                                ),
                              ),
                              Positioned(
                                bottom: 8,
                                right: 8,
                                child: Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                  decoration: BoxDecoration(
                                    color: Colors.black87,
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                  child: const Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Icon(Icons.videocam, size: 12, color: Colors.white),
                                      SizedBox(width: 4),
                                      Text(
                                        'MP4 Video',
                                        style: TextStyle(
                                          color: Colors.white,
                                          fontSize: 10,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 12),
                      ],
                    ),

                  const SizedBox(height: 12),

                  // Action Buttons
                  if (isPending)
                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton.icon(
                            icon: const Icon(Icons.close, size: 18),
                            label: const Text('Reject'),
                            style: OutlinedButton.styleFrom(
                              foregroundColor: Colors.red,
                              side: BorderSide(color: Colors.red.shade300),
                            ),
                            onPressed: () => _showRejectionDialog(property['id'].toString(), property['title']),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: ElevatedButton.icon(
                            icon: const Icon(Icons.check, size: 18),
                            label: const Text('Approve'),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: Colors.green,
                              foregroundColor: Colors.white,
                            ),
                            onPressed: () => _updatePropertyStatus(property['id'].toString(), 'approved'),
                          ),
                        ),
                      ],
                    )
                  else if (status == 'approved')
                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton(
                            onPressed: () => _showPropertyDetails(property),
                            child: const Text('View Details'),
                          ),
                        ),
                        const SizedBox(width: 12),
                        IconButton(
                          icon: const Icon(Icons.attach_money, color: Colors.purple),
                          onPressed: () => _confirmMarkAsSold(property),
                          tooltip: 'Mark as Sold',
                        ),
                        IconButton(
                          icon: const Icon(Icons.delete, color: Colors.red),
                          onPressed: () => _confirmDeleteProperty(property),
                          tooltip: 'Delete Property',
                        ),
                      ],
                    )
                  else if (status == 'rejected' || status == 'inactive')  // For sold or rejected properties
                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton(
                            onPressed: () => _showPropertyDetails(property),
                            child: const Text('View Details'),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: ElevatedButton(
                            onPressed: () => _confirmReactivateProperty(property),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: Colors.blue,
                              foregroundColor: Colors.white,
                            ),
                            child: const Text('Reactivate'),
                          ),
                        ),
                        const SizedBox(width: 12),
                        IconButton(
                          icon: const Icon(Icons.delete, color: Colors.red),
                          onPressed: () => _confirmDeleteProperty(property),
                          tooltip: 'Delete Property',
                        ),
                      ],
                    )
                    // In your property card action buttons section:
                    else if (status == 'sold')
                        Row(
                          children: [
                            Expanded(
                              child: OutlinedButton(
                                onPressed: () => _showPropertyDetails(property),
                                child: const Text('View Details'),
                              ),
                            ),
                            const SizedBox(width: 12),
                            IconButton(
                              icon: const Icon(Icons.refresh, color: Colors.blue),
                              onPressed: () => _confirmReactivateProperty(property),
                              tooltip: 'Reactivate',
                            ),
                            IconButton(
                              icon: const Icon(Icons.delete, color: Colors.red),
                              onPressed: () => _confirmDeleteProperty(property),
                              tooltip: 'Delete Property',
                            ),
                          ],
                        )
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildFeatureItem(IconData icon, String text) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 16, color: Colors.grey),
        const SizedBox(width: 4),
        Text(
          text,
          style: const TextStyle(fontSize: 12, color: Colors.grey),
        ),
      ],
    );
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }
}