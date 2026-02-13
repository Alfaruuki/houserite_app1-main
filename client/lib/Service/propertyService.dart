import 'package:intl/intl.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class PropertyService {
  final supabase = Supabase.instance.client;

  // Get stream of approved properties for homepage
  Stream<List<Map<String, dynamic>>> getPropertiesStream() {
    return supabase
        .from('properties')
        .stream(primaryKey: ['uid'])
        .eq('status', 'approved')
        .order('approved_at', ascending: false)
        .map((properties) => properties.map((property) {
          final imageUrls = (property['image_urls'] as List<dynamic>?)
            ?.map((e) => e.toString())
            .toList() ?? [];

          // Get first 4 characters of UID
          final shortId = property['uid']?.toString().substring(0, 4).toUpperCase() ?? '';

          return {
            ...property,
            'propertyId': property['uid'],
            'shortId': shortId,
            'imageUrls': imageUrls,
            'image': imageUrls.isNotEmpty ? imageUrls[0] : 'assets/placeholder.jpg',
            'price': property['price'] ?? 0,
            'formattedPrice': _formatPrice(property['price']),
          };
    }).toList());
  }

  // Get list of approved properties (single method now)
  Future<List<Map<String, dynamic>>> getApprovedProperties() async {
    final response = await supabase
        .from('properties')
        .select()
        .eq('status', 'approved')
        .order('approved_at', ascending: false);

    if (response.isEmpty) {
      return [];
    }

    return response.map<Map<String, dynamic>>((item) {
      final property = Map<String, dynamic>.from(item);
      final imageUrls = (property['image_urls'] as List<dynamic>?)
          ?.map((e) => e.toString())
          .toList() ??
          [];

      // Get first 4 characters of UID
      final shortId = property['uid']?.toString().substring(0, 4).toUpperCase() ?? '';

      return {
        ...property,
        'propertyId': property['uid'],
        'shortId': shortId,
        'imageUrls': imageUrls,
        'image': imageUrls.isNotEmpty ? imageUrls[0] : 'assets/placeholder.jpg',
        'price': property['price'] ?? 0,
        'formattedPrice': _formatPrice(property['price']),
      };
    }).toList();
  }

  Future<List<Map<String, dynamic>>> getUserSavedProperties(List<String> propertyIds) async {
    if (propertyIds.isEmpty) return [];

    final response = await supabase
        .from('properties')
        .select()
        .inFilter('uid', propertyIds);

    if (response.isEmpty) {
      return [];
    }

    return response.map<Map<String, dynamic>>((item) {
      final property = Map<String, dynamic>.from(item);
      final imageUrls = (property['image_urls'] as List<dynamic>?)
          ?.map((e) => e.toString())
          .toList() ??
          [];

      return {
        ...property,
        'propertyId': property['uid'],
        'image': imageUrls.isNotEmpty ? imageUrls[0] : 'assets/placeholder.jpg',
      };
    }).toList();
  }

  // Format price with currency
  String _formatPrice(dynamic price) {
    final numValue = price is num ? price : double.tryParse(price.toString()) ?? 0;
    return '₦${NumberFormat('#,##0').format(numValue)}';
  }

  // Submit a new property listing
  Future<Map<String, dynamic>> submitPropertyListing({
    required Map<String, dynamic> propertyData,
  }) async {
    final user = supabase.auth.currentUser;
    if (user == null) throw Exception('User not authenticated');

    final newProperty = {
      ...propertyData,
      'sellerInfo': {
        'userId': user.id,
        'userEmail': user.email,
        'userName': user.userMetadata?['full_name'] ?? '',
      },
      'status': 'pending',
      'created_at': DateTime.now().toUtc().toIso8601String(), // ← Use 'created_at' instead of 'timestamp'
    };

    final response = await supabase
        .from('properties')
        .insert(newProperty)
        .select()
        .single();

    return response;
  }

  // Get pending properties (admin only)
  Future<List<Map<String, dynamic>>> getPendingProperties() async {
    final response = await supabase
        .from('properties')
        .select()
        .eq('status', 'pending')
        .order('created_at', ascending: false);

    return response;
  }

  Future<void> approveProperty(String propertyId) async {
    await supabase
        .from('properties')
        .update({
      'status': 'approved',
      'approved_at': DateTime.now().toUtc().toIso8601String(),
    })
        .eq('uid', propertyId);
  }

  // Reject a property (admin only)
  Future<void> rejectProperty(String propertyId, {String? reason}) async {
    await supabase
        .from('properties')
        .update({
      'status': 'rejected',
      'admin_notes': reason,
    })
        .eq('uid', propertyId);
  }
}