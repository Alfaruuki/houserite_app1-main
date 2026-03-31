import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:geocoding/geocoding.dart' as geo;
import 'package:houseriteapp/CheckoutPage.dart';
import 'package:share_plus/share_plus.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:houseriteapp/Service/conversation_service.dart';
import 'package:houseriteapp/ContactSupportPage.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:houseriteapp/full_screen_image_gallery.dart';import 'package:video_player/video_player.dart';import 'package:intl/intl.dart';

class ApartmentDetailPage extends StatefulWidget {
  final List<String> imageUrls;
  final String price; // Total price
  final String basePrice; // Add this - the original price without charges
  final String houseriteCharges; // Add this - service charges amount
  final String description;
  final String location;
  final String title;
  final String propertyId;
  final List<String> amenities;
  final double size; // Add this
  final int bedrooms; // Add this
  final int bathrooms; // Add this
  final String propertyType; // Add this
  final int viewsCount; // ADD THIS - view count parameter
  final String? videoUrl; // ADD THIS - 3D tour video URL

  const ApartmentDetailPage({
    super.key,
    required this.imageUrls,
    required this.price, // Total price
    required this.basePrice, // Add this - the original price without charges
    required this.houseriteCharges, // Add this - service charges amount
    required this.title,
    required this.description,
    required this.location,
    required this.propertyId,
    this.amenities = const [],
    required this.size,
    required this.bedrooms, // Add this
    required this.bathrooms, // Add this
    required this.propertyType, // Add this
    required this.viewsCount, // add this
    this.videoUrl, // Add this
  });

  @override
  State<ApartmentDetailPage> createState() => _ApartmentDetailPageState();
}

class _ApartmentDetailPageState extends State<ApartmentDetailPage> {
  late GoogleMapController mapController;
  LatLng? propertyLocation;
  bool isLoadingLocation = true;
  int _currentImageIndex = 0;
  int _currentViewsCount = 0; // ADD THIS for local state
  final supabase = Supabase.instance.client; // ADD THIS
  VideoPlayerController? _videoPlayerController;  // Add this for video player
  bool _isVideoInitialized = false;  // Add this for video initialization state

  @override
  void initState() {
    super.initState();
    _currentViewsCount = widget.viewsCount; // Initialize with passed value
    _convertAddressToLatLng();
    _incrementPropertyViews(); // ADD THIS - increment views when page loads
    _initializeVideoPlayer();  // Initialize video player
    print("Received image URLs: ${widget.imageUrls}");
  }

  @override
  void dispose() {
    _videoPlayerController?.dispose();  // Dispose video player
    super.dispose();
  }

  void _initializeVideoPlayer() {
    if (widget.videoUrl != null && widget.videoUrl!.isNotEmpty) {
      try {
        _videoPlayerController = VideoPlayerController.networkUrl(
          Uri.parse(widget.videoUrl!),
        )..initialize().then((_) {
          setState(() {
            _isVideoInitialized = true;
          });
        }).catchError((error) {
          print('Error initializing video: $error');
        });
      } catch (e) {
        print('Error creating video player: $e');
      }
    }
  }

  String _formatPrice(String price) {
    try {
      final cleanPrice = price.replaceAll(RegExp(r'[^0-9]'), '');
      final numValue = double.tryParse(cleanPrice) ?? 0;
      return '₦${NumberFormat('#,##0').format(numValue)}';
    } catch (e) {
      return price;
    }
  }

  Future<void> _convertAddressToLatLng() async {
    try {
      final locations = await geo.locationFromAddress(widget.location);
      if (locations.isNotEmpty) {
        setState(() {
          propertyLocation = LatLng(locations.first.latitude, locations.first.longitude);
          isLoadingLocation = false;
        });
      }
    } catch (e) {
      print("Error converting address: $e");
      setState(() {
        isLoadingLocation = false;
      });
    }
  }

  // ADD THIS METHOD - Increment property views
  Future<void> _incrementPropertyViews() async {
    try {
      final user = supabase.auth.currentUser;
      if (user == null) return; // Only logged-in users count views

      // Check if user has already viewed this property in current session
      // You might want to use shared preferences or local storage for persistent tracking

      // Increment in Supabase
      await supabase.rpc('increment_property_views', params: {'property_id': widget.propertyId});

      // Update local state
      setState(() {
        _currentViewsCount = _currentViewsCount + 1;
      });
    } catch (e) {
      debugPrint('Error incrementing view count: $e');
    }
  }

  // ADD THIS METHOD - Format view count nicely
  String _formatViewsCount(int views) {
    if (views >= 1000000) {
      return '${(views / 1000000).toStringAsFixed(1)}M views';
    } else if (views >= 1000) {
      return '${(views / 1000).toStringAsFixed(1)}K views';
    }
    return '$views ${views == 1 ? 'view' : 'views'}';
  }

  void _navigateToCheckout() async {
    try {
      // Get current user
      final user = supabase.auth.currentUser;
      if (user == null) {
        // Handle case where user is not logged in
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Please log in to proceed with checkout')),
        );
        return;
      }

      // Get user email - try multiple sources
      String userEmail = user.email ?? ''; // Get from auth first

      // If auth email is null, try to get from users table
      if (userEmail.isEmpty) {
        final userData = await supabase
            .from('users')
            .select('email')
            .eq('uid', user.id)
            .maybeSingle();

        if (userData != null) {
          userEmail = userData['email'] ?? '';
        }
      }

      // If still no email, use a placeholder
      if (userEmail.isEmpty) {
        userEmail = 'user@example.com'; // Fallback
      }

      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (context) => CheckoutPage(
            propertyImage: widget.imageUrls.isNotEmpty ? widget.imageUrls[0] : 'assets/placeholder.jpg',
            propertyTitle: widget.title,
            propertyPrice: widget.price,
            propertyLocation: widget.location,
            propertyId: widget.propertyId,
          ),
        ),
      );
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error: $e')),
      );
    }
  }

  Future<void> _shareProperty() async {
    const appUrl = 'https://houseriteapp.com';
    final deepLink = '$appUrl/property/${widget.propertyId}';

    final text = '🏡 Check out this property!\n\n'
        '${widget.description}\n'
        '💰 Price: ${widget.price}\n'
        '📍 Location: ${widget.location}\n\n'
        '🔗 View details: $deepLink\n\n'
        'Shared via HouseRite App';

    try {
      await Share.share(
        text,
        subject: 'HouseRite: ${widget.description}',
      );
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Failed to share property'),
          duration: Duration(seconds: 2),
        ),
      );
    }
  }

  Future<void> _launchAppWebsite() async {
    const url = 'https://houseriteapp.com';
    if (await canLaunch(url)) {
      await launch(
        url,
        forceSafariVC: false,
        forceWebView: false,
      );
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Could not launch website'),
          duration: Duration(seconds: 2),
        ),
      );
    }
  }

  Future<void> _handlePropertyEnquiry() async {
    if (widget.propertyId.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Property ID is missing')),
      );
      return;
    }

    final user = supabase.auth.currentUser;
    if (user == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please log in to contact support')),
      );
      return;
    }

    try {
      final existingConversations = await supabase
          .from('conversations')
          .select()
          .eq('user_id', user.id)
          .eq('property_id', widget.propertyId)
          .order('last_message_time', ascending: false);

      String conversationId;

      if (existingConversations.isNotEmpty) {
        conversationId = existingConversations.first['id'];
      } else {
        String userName = 'User';
        try {
          final userProfile = await supabase
              .from('users')
              .select()
              .eq('uid', user.id)
              .maybeSingle();

          if (userProfile != null && userProfile['fullName'] != null) {
            userName = userProfile['fullName'];
          }
        } catch (e) {
          print('Error fetching user profile: $e');
        }

        conversationId = await ConversationService.createNewConversation(
          propertyId: widget.propertyId,
          propertyTitle: widget.title,
          propertyPrice: widget.price,
          propertyLocation: widget.location,
          userId: user.id,
          userName: userName,
          userEmail: user.email ?? '',
          initialMessage: 'Hello! Thanks for your interest in this property. How can I help you?',
        );
      }

      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (context) => ContactSupportPage(
            propertyTitle: widget.title,
            propertyId: widget.propertyId,
            propertyPrice: widget.price,
            propertyLocation: widget.location,
          ),
        ),
      );
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error: ${e.toString()}')),
      );
    }
  }

  // ADD THIS METHOD - Get color based on property type
  Color _getPropertyTypeColor(String type) {
    switch (type.toLowerCase()) {
      case 'sale':
        return Colors.green;
      case 'rental':
        return Colors.blue;
      case 'lease':
        return Colors.orange;
      case 'pre sale':
        return Colors.purple;
      default:
        return Colors.grey;
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    // Calculate prices
    final totalPrice = double.tryParse(widget.price) ?? 0;
    final basePrice = double.tryParse(widget.basePrice) ?? totalPrice;
    final houseriteCharges = double.tryParse(widget.houseriteCharges) ?? 0;

    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => Navigator.pop(context),
        ),
        title: const Text('Property Details'),
        backgroundColor: theme.appBarTheme.backgroundColor,
        elevation: 0,
        iconTheme: IconThemeData(color: theme.appBarTheme.foregroundColor),
        titleTextStyle: TextStyle(
          color: theme.appBarTheme.foregroundColor,
          fontSize: 20,
          fontWeight: FontWeight.bold,
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.share),
            onPressed: _shareProperty,
            tooltip: 'Share this property',
          ),
        ],
      ),
      backgroundColor: theme.colorScheme.surface,
      body: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            GestureDetector(
              onTap: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => FullScreenImageGallery(
                      imageUrls: widget.imageUrls,
                      initialIndex: _currentImageIndex,
                    ),
                  ),
                );
              },
              child: SizedBox(
                height: 300,
                child: Stack(
                  children: [
                    PageView.builder(
                      itemCount: widget.imageUrls.length,
                      itemBuilder: (context, index) {
                        final imageUrl = widget.imageUrls[index];
                        return CachedNetworkImage(
                          imageUrl: imageUrl,
                          fit: BoxFit.cover,
                          width: double.infinity,
                          placeholder: (context, url) => Center(
                            child: CircularProgressIndicator(),
                          ),
                          errorWidget: (context, url, error) {
                            print("Error loading image $url: $error");
                            return Center(
                              child: Icon(Icons.error, color: Colors.red),
                            );
                          },
                        );
                      },
                      onPageChanged: (index) {
                        setState(() => _currentImageIndex = index);
                      },
                    ),
                    Positioned(
                      bottom: 0,
                      left: 0,
                      right: 0,
                      child: Container(
                        height: 60,
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.bottomCenter,
                            end: Alignment.topCenter,
                            colors: [
                              Colors.black.withOpacity(0.7),
                              Colors.transparent,
                            ],
                          ),
                        ),
                      ),
                    ),
                    Positioned(
                      bottom: 16,
                      left: 0,
                      right: 0,
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: List.generate(
                          widget.imageUrls.length,
                              (index) => Container(
                            width: 8,
                            height: 8,
                            margin: EdgeInsets.symmetric(horizontal: 4),
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: _currentImageIndex == index
                                  ? Colors.white
                                  : Colors.white.withOpacity(0.5),
                            ),
                          ),
                        ),
                      ),
                    ),
                    if (widget.imageUrls.length > 1)
                      Positioned(
                        right: 16,
                        bottom: 16,
                        child: Row(
                          children: [
                            Icon(Icons.swipe, color: Colors.white),
                            SizedBox(width: 4),
                            Text(
                              'Swipe to view more',
                              style: TextStyle(color: Colors.white),
                            ),
                          ],
                        ),
                      ),
                  ],
                ),
              ),
            ),
            // 3D Tour Video Section
            if (widget.videoUrl != null && widget.videoUrl!.isNotEmpty)
              Padding(
                padding: const EdgeInsets.all(16.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '3D Tour',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: theme.colorScheme.onSurface,
                      ),
                    ),
                    SizedBox(height: 12),
                    Container(
                      height: 250,
                      width: double.infinity,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(8),
                        color: Colors.black,
                      ),
                      child: _videoPlayerController != null && _isVideoInitialized
                          ? Stack(
                        alignment: Alignment.center,
                        children: [
                          VideoPlayer(_videoPlayerController!),
                          FloatingActionButton(
                            onPressed: () {
                              setState(() {
                                _videoPlayerController!.value.isPlaying
                                    ? _videoPlayerController!.pause()
                                    : _videoPlayerController!.play();
                              });
                            },
                            backgroundColor: Colors.black54,
                            child: Icon(
                              _videoPlayerController!.value.isPlaying
                                  ? Icons.pause
                                  : Icons.play_arrow,
                              color: Colors.white,
                            ),
                          ),
                        ],
                      )
                          : Center(
                        child: _videoPlayerController == null
                            ? Text(
                          'Video unavailable',
                          style: TextStyle(color: Colors.white),
                        )
                            : CircularProgressIndicator(),
                      ),
                    ),
                    SizedBox(height: 20),
                  ],
                ),
              ),
            Padding(
              padding: const EdgeInsets.all(16.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    _formatPrice(widget.price),
                    style: TextStyle(
                      fontSize: 24,
                      fontWeight: FontWeight.bold,
                      color: theme.colorScheme.primary,
                    ),
                  ),
                  Row(
                    children: [
                      Icon(
                        Icons.remove_red_eye,
                        size: 16,
                        color: theme.colorScheme.onSurface.withOpacity(0.7),
                      ),
                      const SizedBox(width: 4),
                      Text(
                        _formatViewsCount(_currentViewsCount),
                        style: TextStyle(
                          fontSize: 14,
                          color: theme.colorScheme.onSurface.withOpacity(0.7),
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                      const Spacer(),
                      // Optional: Add property type badge
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                        decoration: BoxDecoration(
                          color: _getPropertyTypeColor(widget.propertyType),
                          borderRadius: BorderRadius.circular(4),
                        ),
                        child: Text(
                          widget.propertyType,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 12,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),

                  Text(
                    widget.title,
                    style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.w600,
                      color: theme.colorScheme.onSurface,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    widget.location,
                    style: TextStyle(
                      fontSize: 16,
                      color: theme.colorScheme.onSurface.withOpacity(0.7),
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Property ID: ${widget.propertyId}',
                    style: TextStyle(
                      fontSize: 14,
                      color: theme.colorScheme.onSurface.withOpacity(0.7),
                    ),
                  ),
                ],
              ),
            ),

            Divider(height: 1, color: theme.dividerColor),

            Padding(
              padding: const EdgeInsets.all(16.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Location',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: theme.colorScheme.onSurface,
                    ),
                  ),
                  const SizedBox(height: 16),
                  Container(
                    height: 200,
                    decoration: BoxDecoration(
                      border: Border.all(color: theme.dividerColor),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: isLoadingLocation
                        ? Center(child: CircularProgressIndicator())
                        : propertyLocation == null
                        ? Center(child: Text('Location not available'))
                        : GoogleMap(
                      initialCameraPosition: CameraPosition(
                        target: propertyLocation!,
                        zoom: 15,
                      ),
                      markers: {
                        Marker(
                          markerId: const MarkerId('property'),
                          position: propertyLocation!,
                          infoWindow: InfoWindow(
                            title: widget.description,
                            snippet: widget.location,
                          ),
                        ),
                      },
                      onMapCreated: (controller) {
                        setState(() {
                          mapController = controller;
                        });
                      },
                    ),
                  ),
                  const SizedBox(height: 8),
                  GestureDetector(
                    onTap: _launchAppWebsite,
                    child: Text(
                      widget.location,
                      style: TextStyle(
                        fontSize: 16,
                        color: theme.colorScheme.primary,
                        decoration: TextDecoration.underline,
                      ),
                    ),
                  ),
                ],
              ),
            ),

            Divider(height: 1, color: theme.dividerColor),

            Padding(
              padding: const EdgeInsets.all(16.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Details',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: theme.colorScheme.onSurface,
                    ),
                  ),
                  const SizedBox(height: 16),
                  _buildDetailRow(Icons.home, 'Type', widget.propertyType, theme),
                  _buildDetailRow(Icons.aspect_ratio, 'Size', '${widget.size} sqm', theme),
                  _buildDetailRow(Icons.bathtub, 'Bathrooms', widget.bathrooms.toString(), theme),
                  _buildDetailRow(Icons.king_bed, 'Bedrooms',  widget.bedrooms.toString(), theme),
                  _buildDetailRow(Icons.location_on, 'Location', widget.location.split(',')[0], theme),
                ],
              ),
            ),

            Divider(height: 1, color: theme.dividerColor),

            Padding(
              padding: const EdgeInsets.all(16.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Description',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: theme.colorScheme.onSurface,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    widget.description.isEmpty
                        ? 'No description provided.'
                        : widget.description,
                    style: TextStyle(
                      fontSize: 16,
                      height: 1.5,
                      color: theme.colorScheme.onSurface,
                    ),
                  ),
                ],
              ),
            ),

            // Add this after the Description section
            if (widget.amenities.isNotEmpty) ...[
              Divider(height: 1, color: theme.dividerColor),
              Padding(
                padding: const EdgeInsets.all(16.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Amenities & Facilities',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: theme.colorScheme.onSurface,
                      ),
                    ),
                    const SizedBox(height: 12),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: widget.amenities.map((amenity) {
                        return Chip(
                          label: Text(
                            amenity,
                            style: TextStyle(
                              fontSize: 12,
                              color: theme.colorScheme.onSecondaryContainer,
                            ),
                          ),
                          backgroundColor: theme.colorScheme.secondaryContainer,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(16),
                          ),
                        );
                      }).toList(),
                    ),
                  ],
                ),
              ),
            ],



            Padding(
              padding: const EdgeInsets.all(16.0),
              child: Column(
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: ElevatedButton(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: theme.colorScheme.primary,
                            padding: const EdgeInsets.symmetric(vertical: 16),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(8),
                            ),
                          ),
                          onPressed: _handlePropertyEnquiry,
                          child: Text(
                            'Property Enquiry',
                            style: TextStyle(
                              fontSize: 16,
                              color: theme.colorScheme.onPrimary,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: ElevatedButton(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.green[800],
                            padding: const EdgeInsets.symmetric(vertical: 16),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(8),
                            ),
                          ),
                          onPressed: _navigateToCheckout,
                          child: const Text(
                            'Check Out',
                            style: TextStyle(
                              fontSize: 16,
                              color: Colors.white,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDetailRow(IconData icon, String title, String value, ThemeData theme) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12.0),
      child: Row(
        children: [
          Icon(icon, size: 24, color: theme.colorScheme.onSurface.withOpacity(0.7)),
          const SizedBox(width: 16),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: TextStyle(
                  fontSize: 14,
                  color: theme.colorScheme.onSurface.withOpacity(0.7),
                ),
              ),
              Text(
                value,
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w500,
                  color: theme.colorScheme.onSurface,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}