import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:geocoding/geocoding.dart' as geo;
import 'package:houseriteapp/CheckoutPage.dart';
import 'package:share_plus/share_plus.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:houseriteapp/ContactSupportPage.dart';
import 'package:houseriteapp/full_screen_image_gallery.dart';
import 'package:video_player/video_player.dart';
import 'package:intl/intl.dart';
import 'package:houseriteapp/Service/api_service.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';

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
  late LatLng propertyLocation; // Initialize with default value
  bool isLoadingLocation = true;
  int _currentImageIndex = 0;
  int _currentViewsCount = 0; // ADD THIS for local state
  final _secureStorage = const FlutterSecureStorage();
  Set<Marker> markers = {};
  VideoPlayerController? _videoPlayerController;  // Add this for video player
  bool _isVideoInitialized = false;  // Add this for video initialization state

  static const String apiUrl = 'https://houseriteapp-main-backend-production.up.railway.app/api/v1';

  @override
  void initState() {
    super.initState();
    // Set default location immediately (Lagos, Nigeria)
    propertyLocation = const LatLng(6.5244, 3.3792);
    _updateMarkers(); // Initialize markers with default location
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
    debugPrint('🎬 _initializeVideoPlayer called - videoUrl: ${widget.videoUrl}');
    debugPrint('🎬 videoUrl is null: ${widget.videoUrl == null}');
    debugPrint('🎬 videoUrl isEmpty: ${widget.videoUrl?.isEmpty}');
    if (widget.videoUrl != null && widget.videoUrl!.isNotEmpty) {
      try {
        debugPrint('🎬 Creating video controller for: ${widget.videoUrl}');
        _videoPlayerController = VideoPlayerController.networkUrl(
          Uri.parse(widget.videoUrl!),
        )..initialize().then((_) {
          debugPrint('✅ Video initialized successfully');
          setState(() {
            _isVideoInitialized = true;
          });
        }).catchError((error) {
          debugPrint('❌ Error initializing video: $error');
          print('Error initializing video: $error');
        });
      } catch (e) {
        debugPrint('❌ Error creating video player: $e');
        print('Error creating video player: $e');
      }
    } else {
      debugPrint('⚠️ videoUrl is null or empty');
    }
  }

  void _enterFullScreen() {
    if (_videoPlayerController != null && _isVideoInitialized) {
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (context) => Scaffold(
            backgroundColor: Colors.black,
            appBar: AppBar(
              backgroundColor: Colors.black,
              elevation: 0,
              leading: IconButton(
                icon: const Icon(Icons.close, color: Colors.white),
                onPressed: () => Navigator.pop(context),
              ),
            ),
            body: Center(
              child: AspectRatio(
                aspectRatio: _videoPlayerController!.value.aspectRatio,
                child: Stack(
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
                ),
              ),
            ),
          ),
        ),
      );
    }
  }

  String _formatPrice(String price) {
    try {
      // Try to parse as double first (handles "4400000.0" correctly)
      final numValue = double.tryParse(price) ?? 0;
      return '₦${NumberFormat('#,##0').format(numValue)}';
    } catch (e) {
      // Fallback: if not a pure number, remove non-digits and format
      final cleanPrice = price.replaceAll(RegExp(r'[^0-9]'), '');
      final numValue = double.tryParse(cleanPrice) ?? 0;
      return '₦${NumberFormat('#,##0').format(numValue)}';
    }
  }

  Future<void> _convertAddressToLatLng() async {
    try {
      // Check if location is empty, null, or just whitespace
      String trimmedLocation = widget.location.trim();
      if (trimmedLocation.isEmpty) {
        print("Location is empty or whitespace, using default coordinates");
        setState(() {
          propertyLocation = const LatLng(6.5244, 3.3792);
          _updateMarkers();
          isLoadingLocation = false;
        });
        return;
      }

      try {
        final locations = await geo.locationFromAddress(trimmedLocation);
        if (locations.isNotEmpty && mounted) {
          final lat = locations.first.latitude;
          final lng = locations.first.longitude;
          print("✅ Geocoded address: $trimmedLocation -> Lat: $lat, Lng: $lng");
          setState(() {
            propertyLocation = LatLng(lat, lng);
            _updateMarkers();
            isLoadingLocation = false;
          });
        } else if (mounted) {
          print("⚠️ No locations found for address: $trimmedLocation, using default");
          setState(() {
            _updateMarkers();
            isLoadingLocation = false;
          });
        }
      } on Exception catch (geocodeError) {
        print("❌ Geocoding error: $geocodeError");
        if (mounted) {
          print("⚠️ Falling back to default location");
          setState(() {
            _updateMarkers();
            isLoadingLocation = false;
          });
        }
      }
    } catch (e) {
      print("Error in _convertAddressToLatLng: $e");
      if (mounted) {
        setState(() {
          _updateMarkers();
          isLoadingLocation = false;
        });
      }
    }
  }

  void _updateMarkers() {
    markers = {
      Marker(
        markerId: const MarkerId('property'),
        position: propertyLocation,
        infoWindow: InfoWindow(
          title: widget.title,
          snippet: widget.location,
        ),
      ),
    };
  }

  // ADD THIS METHOD - Increment property views
  Future<void> _incrementPropertyViews() async {
    try {
      // Call FastAPI endpoint to increment views
      await ApiService.incrementPropertyViews(
        propertyId: widget.propertyId,
      );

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
      // Try to get token from arguments or use null (will use fallback in CheckoutPage)
      final args = ModalRoute.of(context)?.settings.arguments as Map<String, dynamic>?;
      final token = args?['token'] as String?;
      
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (context) => CheckoutPage(
            propertyImage: widget.imageUrls.isNotEmpty ? widget.imageUrls[0] : 'assets/placeholder.jpg',
            propertyTitle: widget.title,
            propertyPrice: widget.price,
            propertyLocation: widget.location,
            propertyId: widget.propertyId,
            token: token,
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
    const appUrl = 'https://houserite.ng';
    final deepLink = '$appUrl/property/${widget.propertyId}';
    final formattedPrice = _formatPrice(widget.price);

    final text = '🏡 Check out this property!\n\n'
        '${widget.description}\n'
        '💰 Price: $formattedPrice\n'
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

  Future<void> _downloadMedia(String mediaUrl, String mediaType) async {
    try {
      final uri = Uri.parse(mediaUrl);
      final launched = await launchUrl(uri, mode: LaunchMode.externalApplication);

      if (!launched && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Could not open $mediaType download link')),
        );
        return;
      }

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Opening $mediaType for download...'),
            duration: const Duration(seconds: 2),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to download $mediaType: $e')),
        );
      }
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

    try {
      final token = await _secureStorage.read(key: 'auth_token');
      if (token == null) {
        // If not logged in, just open new conversation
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
        return;
      }

      // Check for existing conversation for this property
      final response = await http.get(
        Uri.parse('$apiUrl/conversations'),
        headers: {
          'Authorization': 'Bearer $token',
          'Content-Type': 'application/json',
        },
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body) as List;
        final conversations = data.cast<Map<String, dynamic>>();
        
        // Find conversation for this property
        final existingConversation = conversations.firstWhere(
          (conv) => conv['property_id'].toString() == widget.propertyId,
          orElse: () => <String, dynamic>{},
        );

        if (existingConversation.isNotEmpty) {
          // Open existing conversation
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (context) => ContactSupportPage(
                propertyTitle: widget.title,
                propertyId: widget.propertyId,
                propertyPrice: widget.price,
                propertyLocation: widget.location,
                conversationId: existingConversation['id'],
              ),
            ),
          );
        } else {
          // Create new conversation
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
        }
      } else {
        // If API call fails, just create new conversation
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
      }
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
                        return Image(
                          image: NetworkImage(imageUrl),
                          fit: BoxFit.cover,
                          width: double.infinity,
                          loadingBuilder: (context, child, loadingProgress) {
                            if (loadingProgress == null) return child;
                            return Center(
                              child: CircularProgressIndicator(),
                            );
                          },
                          errorBuilder: (context, error, stackTrace) {
                            print("❌ Error loading image $imageUrl: $error");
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
                    if (widget.imageUrls.isNotEmpty)
                      Positioned(
                        top: 16,
                        right: 16,
                        child: Container(
                          decoration: BoxDecoration(
                            color: Colors.black.withOpacity(0.45),
                            shape: BoxShape.circle,
                          ),
                          child: IconButton(
                            tooltip: 'Download image',
                            icon: const Icon(Icons.download, color: Colors.white),
                            onPressed: () {
                              final currentImage = widget.imageUrls[_currentImageIndex];
                              _downloadMedia(currentImage, 'image');
                            },
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
            // 3D Tour Video Section
            if (widget.videoUrl != null && widget.videoUrl!.isNotEmpty) ...[
              Padding(
                padding: const EdgeInsets.all(16.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '🎬 3D Tour',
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
                          AspectRatio(
                            aspectRatio: _videoPlayerController!.value.aspectRatio,
                            child: VideoPlayer(_videoPlayerController!),
                          ),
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
                          Positioned(
                            top: 8,
                            right: 8,
                            child: FloatingActionButton.small(
                              onPressed: _enterFullScreen,
                              backgroundColor: Colors.black54,
                              child: Icon(Icons.fullscreen, color: Colors.white),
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
                    const SizedBox(height: 10),
                    SizedBox(
                      width: double.infinity,
                      child: OutlinedButton.icon(
                        onPressed: () => _downloadMedia(widget.videoUrl!, 'video'),
                        icon: const Icon(Icons.download),
                        label: const Text('Download Video'),
                      ),
                    ),
                    SizedBox(height: 20),
                  ],
                ),
              ),
            ] else ...[
              SizedBox.shrink(),
            ],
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
                        : kIsWeb
                            ? Center(
                                child: Column(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    Icon(Icons.location_on, size: 48, color: theme.primaryColor),
                                    const SizedBox(height: 8),
                                    Text(
                                      'Location: ${widget.location}',
                                      textAlign: TextAlign.center,
                                      style: TextStyle(fontSize: 14),
                                    ),
                                  ],
                                ),
                              )
                            : GoogleMap(
                                initialCameraPosition: CameraPosition(
                                  target: propertyLocation,
                                  zoom: 15,
                                ),
                                markers: markers,
                                mapType: MapType.normal,
                                myLocationButtonEnabled: true,
                                myLocationEnabled: false,
                                compassEnabled: true,
                                zoomControlsEnabled: true,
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
                  _buildDetailRow(Icons.king_bed, 'Bedrooms', widget.bedrooms.toString(), theme),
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
                    widget.description.isEmpty ? 'No description provided.' : widget.description,
                    style: TextStyle(
                      fontSize: 16,
                      height: 1.5,
                      color: theme.colorScheme.onSurface,
                    ),
                  ),
                ],
              ),
            ),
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
              padding: const EdgeInsets.only(bottom: 80),
              child: SizedBox(height: 8),
            ),
          ],
        ),
      ),
      bottomNavigationBar: SafeArea(
        top: false,
        child: Container(
          padding: const EdgeInsets.all(16.0),
          decoration: BoxDecoration(
            color: theme.colorScheme.surface,
            border: Border(top: BorderSide(color: theme.dividerColor)),
          ),
          child: Row(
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