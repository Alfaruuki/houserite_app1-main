import 'package:flutter/material.dart';
import 'package:houseriteapp/apartmentDetailPage.dart';
//import 'package:houseriteapp/Service/propertyService.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:intl/intl.dart';
import 'package:houseriteapp/Service/api_service.dart';
import 'dart:convert';

class SavedPage extends StatelessWidget {
  final Map<String, bool> favorites;
    // Remove PropertyService, use ApiService instead

  SavedPage({
    super.key,
    required this.favorites,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Saved Properties'),
        backgroundColor: Colors.white,
        elevation: 0,
        iconTheme: const IconThemeData(color: Colors.black),
        titleTextStyle: const TextStyle(
          color: Colors.black,
          fontSize: 20,
          fontWeight: FontWeight.bold,
        ),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: FutureBuilder<List<Map<String, dynamic>>>(
        future: ApiService.getProperties(),
        // If you have ApiService, use: future: ApiService.getProperties(),
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return Center(child: Text('Error: ${snapshot.error}'));
          }

          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          final properties = snapshot.data ?? [];
          final favoriteProperties = properties.where((property) {
            // Use imageUrl for matching instead of 'image'
            final imageUrl = property['image_urls'] != null &&
                (property['image_urls'] as List).isNotEmpty
                ? (property['image_urls'] as List)[0]
                : property['image'] ?? '';
            return favorites[imageUrl] == true;
          }).toList();

          if (favoriteProperties.isEmpty) {
            return const Center(
              child: Text(
                'No favorites yet',
                style: TextStyle(fontSize: 16),
              ),
            );
          }

          return ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: favoriteProperties.length,
            itemBuilder: (context, index) {
              final property = favoriteProperties[index];
              // Get the correct image URL
              final imageUrls = (property['image_urls'] as List<dynamic>?)?.cast<String>() ?? [];
              final imageUrl = imageUrls.isNotEmpty
                  ? imageUrls[0]
                  : property['image'] ?? '';

              return _buildSavedPropertyCard(
                context: context,
                property: property,
                imagePath: imageUrl,
                title: property['title'] ?? '',
                description: property['description'] ?? '',
                location: property['location'] ?? '',
                propertyId: property['id']?.toString() ?? '',
              );
            },
          );
        },
      ),
    );
  }

  Widget _buildSavedPropertyCard({
    required BuildContext context,
    required String imagePath,
    required String title,
    required String description,
    required String location,
    required String propertyId,
    required Map<String, dynamic> property,
  }) {
    // Get the total price with charges, fallback to base price if total_price doesn't exist
    final dynamic priceValue = property['total_price'] ?? property['price'] ?? 0;

    // Format the price
    String formattedPrice;
    try {
      final num priceNum = priceValue is String
          ? num.tryParse(priceValue.replaceAll(RegExp(r'[^0-9.]'), '')) ?? 0
          : (priceValue as num? ?? 0);

      formattedPrice = '₦${NumberFormat('#,##0').format(priceNum)}';
    } catch (e) {
      formattedPrice = '₦0';
    }

    // Get all image URLs from the property data
    final List<String> imageUrls = (property['image_urls'] as List<dynamic>?)
        ?.map((e) => e.toString())
        .toList() ??
        [imagePath.isNotEmpty ? imagePath : 'assets/placeholder.jpg'];

    // Get base price and charges for detail page
    final basePrice = property['price'] ?? 0;
    final houseriteCharges = property['houserite_charges'] ?? 0;

    return Card(
      margin: const EdgeInsets.only(bottom: 16),
      elevation: 2,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: () {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (context) => ApartmentDetailPage(
                imageUrls: imageUrls,
                price: priceValue.toString(), // Total price with charges
                basePrice: basePrice.toString(), // Base price
                houseriteCharges: houseriteCharges.toString(), // Service charges
                title: title,
                description: description,
                location: location,
                propertyId: propertyId,
                amenities: (property['amenities'] as List<dynamic>?)?.cast<String>() ?? [],
                size: property['size'] ?? 0,
                bedrooms: property['bedrooms'] ?? 0, // Add this
                bathrooms: property['bathrooms'] ?? 0, // Add this
                propertyType: property['listing_type'] ?? 'Property', // Add this
                viewsCount: property['views_count'] as int? ?? 0, // AD
              ),
            ),
          );
        },
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            ClipRRect(
              borderRadius: const BorderRadius.horizontal(
                left: Radius.circular(12),
              ),
              child: imagePath.startsWith('http') || imagePath.startsWith('data:image')
                  ? imagePath.startsWith('data:image')
                      ? Image.memory(
                          const Base64Decoder().convert(
                            imagePath.split(',')[1],
                          ),
                          width: 120,
                          height: 120,
                          fit: BoxFit.cover,
                          errorBuilder: (context, error, stackTrace) => Container(
                            width: 120,
                            height: 120,
                            color: Colors.grey[200],
                            child: const Icon(Icons.home, color: Colors.grey),
                          ),
                        )
                      : CachedNetworkImage(
                          imageUrl: imagePath,
                          width: 120,
                          height: 120,
                          fit: BoxFit.cover,
                          placeholder: (context, url) => Container(
                            color: Colors.grey[200],
                            child: const Icon(Icons.home, color: Colors.grey),
                          ),
                          errorWidget: (context, url, error) => Container(
                            color: Colors.grey[200],
                            child: const Icon(Icons.error, color: Colors.grey),
                          ),
                        )
                  : Image.asset(
                      imagePath,
                      width: 120,
                      height: 120,
                      fit: BoxFit.cover,
                      errorBuilder: (context, error, stackTrace) => Container(
                        width: 120,
                        height: 120,
                        color: Colors.grey[200],
                        child: const Icon(Icons.home, color: Colors.grey),
                      ),
                    ),
            ),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      formattedPrice,
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    // Show service fee information if available
                    if (property['houserite_charges'] != null &&
                        (property['houserite_charges'] as num) > 0)
                      Padding(
                        padding: const EdgeInsets.only(top: 2),
                        child: Text(
                          'Includes service fee',
                          style: TextStyle(
                            fontSize: 10,
                            color: Colors.grey[600],
                            fontStyle: FontStyle.italic,
                          ),
                        ),
                      ),
                    const SizedBox(height: 4),
                    Text(
                      title,
                      style: const TextStyle(
                        fontSize: 14,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      location,
                      style: TextStyle(
                        fontSize: 12,
                        color: Colors.grey[600],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}