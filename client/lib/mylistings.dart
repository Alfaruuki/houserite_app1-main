import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'dart:typed_data';
import 'dart:convert';
import 'dart:math' show min;
import 'package:intl/intl.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:houseriteapp/Service/api_service.dart';

class MyListingsPage extends StatefulWidget {
  const MyListingsPage({super.key});

  @override
  State<MyListingsPage> createState() => _MyListingsPageState();
}

class _MyListingsPageState extends State<MyListingsPage> {

    Future<void> _markListingAsSold(String listingId) async {
      try {
        final token = await const FlutterSecureStorage().read(key: 'auth_token');
        if (token == null || token.isEmpty) {
          throw Exception('You must be logged in to update a listing');
        }
        await ApiService.updateProperty(
          propertyId: listingId,
          propertyUpdate: {'status': 'sold'},
          token: token,
        );
        await _loadListings();
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Listing marked as SOLD!')),
          );
        }
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Error marking as sold: $e')),
          );
        }
      }
    }
  final _formKey = GlobalKey<FormState>();
  final TextEditingController _titleController = TextEditingController();
  final TextEditingController _priceController = TextEditingController();
  final TextEditingController _descriptionController = TextEditingController();
  final TextEditingController _locationController = TextEditingController();
  final TextEditingController _sizeController = TextEditingController();
  final TextEditingController _bedroomsController = TextEditingController();
  final TextEditingController _bathroomsController = TextEditingController();
  // Add these TextEditingControllers for custom amenities
  final TextEditingController _basicOthersController = TextEditingController();
  final TextEditingController _outdoorOthersController = TextEditingController();
  final TextEditingController _securityOthersController = TextEditingController();
  final TextEditingController _additionalOthersController = TextEditingController();

  String? _listingType;
  final List<XFile> _imageFiles = [];
  XFile? _videoFile;
  bool _isSubmitting = false;
  bool _isLoadingListings = true;
  List<Map<String, dynamic>> _pendingListings = [];
  List<Map<String, dynamic>> _approvedListings = [];
  // Add these Lists to store custom amenities
  final List<String> _customBasicAmenities = [];
  final List<String> _customOutdoorAmenities = [];
  final List<String> _customSecurityAmenities = [];
  final List<String> _customAdditionalAmenities = [];

  // ADD THESE FACILITY BOOLEAN VARIABLES
  bool _hasSwimmingPool = false;
  bool _hasGym = false;
  bool _hasParking = false;
  bool _hasSecurity = false;
  bool _hasGarden = false;
  bool _hasBalcony = false;
  bool _hasAirConditioning = false;
  bool _hasFurnished = false;
  bool _hasPetFriendly = false;
  bool _hasElevator = false;
  bool _hasInternet = false;
  bool _hasCableTV = false;
  bool _hasLaundry = false;
  bool _hasPlayground = false;
  bool _hasBarbecueArea = false;
  bool _hasBusinessCenter = false;
  bool _hasSpa = false;
  bool _hasTennisCourt = false;
  bool _hasBasketballCourt = false;
  bool _hasJacuzzi = false;
  bool _hasSauna = false;

  // Add these for service charges
  double? _houseriteCharges;
  double? _totalAmountWithCharges;
  bool _agreeToTerms = false;
  double _serviceChargePercentage = 0.0;

  double _parsePrice(String price) {
    final cleanPrice = price.replaceAll(RegExp(r'[^0-9]'), '');
    return double.tryParse(cleanPrice) ?? 0;
  }

  String _formatPrice(String value) {
    if (value.isEmpty) return '';
    String digits = value.replaceAll(RegExp(r'[^0-9]'), '');
    num number = num.tryParse(digits) ?? 0;
    return '₦${NumberFormat('#,##0').format(number)}';
  }

  @override
  void initState() {
    super.initState();
    _priceController.addListener(_onPriceChanged);
    _loadListings();
  }

  @override
  void dispose() {
    _priceController.removeListener(_onPriceChanged);
    _priceController.dispose();
    _basicOthersController.dispose();
    _outdoorOthersController.dispose();
    _securityOthersController.dispose();
    _additionalOthersController.dispose();
    super.dispose();
  }

  void _onPriceChanged() {
    final text = _priceController.text;
    final cursorPosition = _priceController.selection.extentOffset;
    final digits = text.replaceAll(RegExp(r'[^0-9]'), '');
    final formatted = _formatPrice(digits);

    if (formatted != text) {
      final offset = formatted.length - text.length;
      final newPosition = cursorPosition + offset;

      _priceController.value = TextEditingValue(
        text: formatted,
        selection: TextSelection.collapsed(
            offset: newPosition.clamp(0, formatted.length)),
      );
    }
  }

  Future<void> _loadListings() async {
    try {
      final token = await const FlutterSecureStorage().read(key: 'auth_token');
      
      if (token == null || token.isEmpty) {
        setState(() => _isLoadingListings = false);
        return;
      }

      // Backend already scopes non-admin users to their own listings.
      final listingsResponse = await ApiService.getProperties(
        token: token,
        limit: 100,
      );

      final pendingResponse = listingsResponse.where((listing) {
        final status = (listing['status'] ?? '').toString().toLowerCase();
        return status == 'pending';
      }).toList();

      final approvedResponse = listingsResponse.where((listing) {
        final status = (listing['status'] ?? '').toString().toLowerCase();
        return status == 'approved';
      }).toList();

      setState(() {
        _pendingListings = List<Map<String, dynamic>>.from(pendingResponse);
        _approvedListings = List<Map<String, dynamic>>.from(approvedResponse);
        _isLoadingListings = false;
      });

      debugPrint('Pending: ${_pendingListings.length}, Approved: ${_approvedListings.length}');
    } catch (e) {
      debugPrint('Error loading listings: $e');
      setState(() => _isLoadingListings = false);

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error loading listings: $e')),
        );
      }
    }
  }

  Future<void> _pickImages() async {
    final pickedFiles = await ImagePicker().pickMultiImage(
      imageQuality: 85,
      maxWidth: 1200,
    );

    if (pickedFiles.isNotEmpty) {
      setState(() {
        _imageFiles.addAll(pickedFiles);
      });
    }
  }

  Future<void> _pickVideo() async {
    final pickedFile = await ImagePicker().pickVideo(
      source: ImageSource.gallery,
      maxDuration: const Duration(minutes: 30),
    );

    if (pickedFile != null) {
      debugPrint('🎥 Video picked: ${pickedFile.path}');
      setState(() {
        _videoFile = pickedFile;
      });
      debugPrint('✅ Video file set: ${_videoFile?.path}');

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Video selected successfully')),
        );
      }
    }
  }

  Future<void> _submitListing() async {
    if (!_formKey.currentState!.validate()) return;
    if (_imageFiles.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Please add at least one image')));
      return;
    }

    if (!_agreeToTerms) {
      ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('You must agree to the HouseRite terms and charges')));
      return;
    }

    setState(() => _isSubmitting = true);

    try {
      List<String> imageUrls = [];
      for (var file in _imageFiles) {
        final url = await _uploadImage(file);
        if (url.isNotEmpty) {
          imageUrls.add(url);
        } else {
          throw Exception('Failed to upload image: ${file.name}');
        }
      }

      debugPrint('Received image URLs: $imageUrls');
      if (imageUrls.isEmpty) {
        throw Exception('no image url were recieved');
      }

      final token = await const FlutterSecureStorage().read(key: 'auth_token');
      if (token == null) throw Exception('User not logged in');

      final basePrice = _parsePrice(_priceController.text);
      final serviceChargePercentage = _getServiceChargePercentage();
      final houseriteCharges = basePrice * (serviceChargePercentage / 100);
      final totalAmount = basePrice + houseriteCharges;

      List<String> selectedFacilities = [];
      if (_hasSwimmingPool) selectedFacilities.add('Swimming Pool');
      if (_hasGym) selectedFacilities.add('Gym');
      if (_hasParking) selectedFacilities.add('Parking');
      if (_hasSecurity) selectedFacilities.add('Security');
      if (_hasGarden) selectedFacilities.add('Garden');
      if (_hasBalcony) selectedFacilities.add('Balcony');
      if (_hasAirConditioning) selectedFacilities.add('Air Conditioning');
      if (_hasFurnished) selectedFacilities.add('Furnished');
      if (_hasPetFriendly) selectedFacilities.add('Pet Friendly');
      if (_hasElevator) selectedFacilities.add('Elevator');
      if (_hasInternet) selectedFacilities.add('Internet');
      if (_hasCableTV) selectedFacilities.add('Cable TV');
      if (_hasLaundry) selectedFacilities.add('Laundry');
      if (_hasPlayground) selectedFacilities.add('Playground');
      if (_hasBarbecueArea) selectedFacilities.add('Barbecue Area');
      if (_hasBusinessCenter) selectedFacilities.add('Business Center');
      if (_hasSpa) selectedFacilities.add('Spa');
      if (_hasTennisCourt) selectedFacilities.add('Tennis Court');
      if (_hasBasketballCourt) selectedFacilities.add('Basketball Court');
      if (_hasJacuzzi) selectedFacilities.add('Jacuzzi');
      if (_hasSauna) selectedFacilities.add('Sauna');

      selectedFacilities.addAll(_customBasicAmenities);
      selectedFacilities.addAll(_customOutdoorAmenities);
      selectedFacilities.addAll(_customSecurityAmenities);
      selectedFacilities.addAll(_customAdditionalAmenities);

      final temporaryListingId = 'temp_${DateTime.now().millisecondsSinceEpoch}';
      final temporaryListing = {
        'uid': temporaryListingId,
        'title': _titleController.text,
        'price': basePrice,
        'houserite_charges': houseriteCharges,
        'total_price': totalAmount,
        'service_charge_percentage': serviceChargePercentage,
        'description': _descriptionController.text,
        'location': _locationController.text,
        'bedrooms': int.tryParse(_bedroomsController.text) ?? 0,
        'bathrooms': int.tryParse(_bathroomsController.text) ?? 0,
        'size': double.tryParse(_sizeController.text) ?? 0,
        'listing_type': _listingType,
        'image_urls': imageUrls,
        'amenities': selectedFacilities,
        'status': 'pending',
        'created_at': DateTime.now().toIso8601String(),
      };

      setState(() {
        _pendingListings.insert(0, temporaryListing);
      });

      // Submit the property using FastAPI
      debugPrint('📤 Creating property with video: ${_videoFile?.name}');
      await ApiService.createProperty(
        title: _titleController.text,
        location: _locationController.text,
        listingType: _listingType ?? 'apartment',
        price: basePrice,
        description: _descriptionController.text,
        size: double.tryParse(_sizeController.text),
        bedrooms: int.tryParse(_bedroomsController.text),
        bathrooms: int.tryParse(_bathroomsController.text),
        amenities: selectedFacilities,
        imageUrls: imageUrls,
        videoFile: _videoFile,  // Pass XFile directly instead of path
        houseriteCharges: 0,
        serviceChargePercentage: serviceChargePercentage,
        token: token,
      );
      debugPrint('✅ Property created successfully');

      await _loadListings();

      _clearForm();

      setState(() {
        _isSubmitting = false;
      });

      ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Listing submitted for approval!')));
    } catch (e) {
      setState(() {
        _isSubmitting = false;
        _pendingListings.removeWhere((listing) =>
            listing['uid'].toString().startsWith('temp_'));
      });

      ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error submitting: ${e.toString()}')));

      await _loadListings();
    }
  }

  double _getServiceChargePercentage() {
    switch (_listingType) {
      case 'Rental':
        return 10.0;  // 10% as actual percentage, not decimal
      case 'Sale':
      case 'Pre Sale':
        return 5.0;  // 5% as actual percentage, not decimal
      default:
        return 5.0;
    }
  }

  Future<String> _uploadImage(XFile file) async {
    try {
      // Read file as bytes
      final fileBytes = await file.readAsBytes();
      
      debugPrint('📸 Image file: ${file.name}, Size: ${fileBytes.length} bytes');
      
      // Get auth token
      final token = await const FlutterSecureStorage().read(key: 'auth_token');
      
      // Upload to S3
      final imageUrl = await ApiService.uploadImage(
        imageBytes: fileBytes,
        fileName: file.name,
        token: token,
      );
      
      debugPrint('✅ Image URL received: $imageUrl');
      return imageUrl;
      
    } catch (e) {
      debugPrint('❌ Error uploading image: $e');
      rethrow;
    }
  }

  void _clearForm() {
    _titleController.clear();
    _priceController.clear();
    _descriptionController.clear();
    _locationController.clear();
    _bedroomsController.clear();
    _bathroomsController.clear();
    _sizeController.clear(); // Add this line
    _listingType = null;

    _basicOthersController.clear();
    _outdoorOthersController.clear();
    _securityOthersController.clear();
    _additionalOthersController.clear();

    setState(() {
      _imageFiles.clear();
      _videoFile = null;  // Clear video file
      _hasSwimmingPool = false;
      _hasGym = false;
      _hasParking = false;
      _hasSecurity = false;
      _hasGarden = false;
      _hasBalcony = false;
      _hasAirConditioning = false;
      _hasFurnished = false;
      _hasPetFriendly = false;
      _hasElevator = false;
      _hasInternet = false;
      _hasCableTV = false;
      _hasLaundry = false;
      _hasPlayground = false;
      _hasBarbecueArea = false;
      _hasBusinessCenter = false;
      _hasSpa = false;
      _hasTennisCourt = false;
      _hasBasketballCourt = false;
      _hasJacuzzi = false;
      _hasSauna = false;

      _customBasicAmenities.clear();
      _customOutdoorAmenities.clear();
      _customSecurityAmenities.clear();
      _customAdditionalAmenities.clear();

      _houseriteCharges = null;
      _totalAmountWithCharges = null;
      _agreeToTerms = false;
      _serviceChargePercentage = 0.0;
    });
  }

  Future<void> _deleteListing(String id, bool isPending) async {
    try {
      if (id.isEmpty || id.startsWith('temp_')) {
        setState(() {
          _pendingListings.removeWhere((listing) =>
              (listing['id']?.toString() ?? listing['uid']?.toString() ?? '') == id);
        });
        return;
      }

      final token = await const FlutterSecureStorage().read(key: 'auth_token');
      if (token == null || token.isEmpty) {
        throw Exception('You must be logged in to delete a listing');
      }

      await ApiService.deleteProperty(
        propertyId: id,
        token: token,
      );

      setState(() {
        _pendingListings.removeWhere((listing) =>
            (listing['id']?.toString() ?? listing['uid']?.toString() ?? '') == id);
        _approvedListings.removeWhere((listing) =>
            (listing['id']?.toString() ?? listing['uid']?.toString() ?? '') == id);
      });

      ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Listing deleted successfully')));
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error deleting listing: $e')));
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final bottomSafeInset = MediaQuery.of(context).padding.bottom;

    return DefaultTabController(
      length: 2,
      child: Scaffold(
        backgroundColor: theme.colorScheme.surface,
        appBar: AppBar(
          backgroundColor: theme.appBarTheme.backgroundColor,
          foregroundColor: theme.appBarTheme.foregroundColor,
          title: Text('My Listings'),
          bottom: TabBar(
            tabs: [
              Tab(text: 'Add New'),
              Tab(text: 'My Submissions'),
            ],
          ),
        ),
        body: TabBarView(
          children: [
            SingleChildScrollView(
              padding: EdgeInsets.all(16),
              child: Form(
                key: _formKey,
                child: Column(
                  children: [
                    GestureDetector(
                      onTap: _pickImages,
                      child: Container(
                        height: 150,
                        decoration: BoxDecoration(
                          border: Border.all(color: Colors.grey),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: _imageFiles.isEmpty
                            ? Center(child: Icon(Icons.add_a_photo, size: 50))
                            : ListView.builder(
                          scrollDirection: Axis.horizontal,
                          itemCount: _imageFiles.length,
                          itemBuilder: (ctx, index) => Padding(
                            padding: EdgeInsets.all(8.0),
                            child: Stack(
                              children: [
                                FutureBuilder<Uint8List>(
                                  future: _imageFiles[index].readAsBytes(),
                                  builder: (context, snapshot) {
                                    if (snapshot.connectionState == ConnectionState.done && snapshot.hasData) {
                                      return Image.memory(
                                        snapshot.data!,
                                        height: 140,
                                        width: 140,
                                        fit: BoxFit.cover,
                                      );
                                    }
                                    return SizedBox(
                                      width: 140,
                                      height: 140,
                                      child: Center(child: CircularProgressIndicator()),
                                    );
                                  },
                                ),
                                Positioned(
                                  top: 0,
                                  right: 0,
                                  child: IconButton(
                                    icon: Icon(Icons.close, color: Colors.red),
                                    onPressed: () {
                                      setState(() {
                                        _imageFiles.removeAt(index);
                                      });
                                    },
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                    SizedBox(height: 20),

                    // Video Upload Section
                    GestureDetector(
                      onTap: _pickVideo,
                      child: Container(
                        height: 120,
                        decoration: BoxDecoration(
                          border: Border.all(
                            color: _videoFile != null ? Colors.green : Colors.grey,
                            width: 2,
                          ),
                          borderRadius: BorderRadius.circular(8),
                          color: _videoFile != null
                              ? Colors.green.withOpacity(0.1)
                              : Colors.transparent,
                        ),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(
                              _videoFile != null ? Icons.videocam : Icons.add_circle_outline,
                              size: 50,
                              color:
                                  _videoFile != null ? Colors.green : Colors.grey,
                            ),
                            SizedBox(height: 8),
                            Text(
                              _videoFile != null
                                  ? 'Video: ${_videoFile!.name.split('/').last}'
                                  : 'Tap to add 3D tour video',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                color: _videoFile != null
                                    ? Colors.green
                                    : Colors.grey,
                              ),
                            ),
                            if (_videoFile != null)
                              Padding(
                                padding: const EdgeInsets.only(top: 8.0),
                                child: GestureDetector(
                                  onTap: () {
                                    setState(() {
                                      _videoFile = null;
                                    });
                                  },
                                  child: Text(
                                    'Clear video',
                                    style: TextStyle(
                                      color: Colors.red,
                                      fontSize: 12,
                                      decoration: TextDecoration.underline,
                                    ),
                                  ),
                                ),
                              ),
                          ],
                        ),
                      ),
                    ),
                    SizedBox(height: 8),
                    Text(
                      'Optional: Upload MP4 video (max 80MB) for 3D property tour',
                      style: TextStyle(
                        fontSize: 12,
                        color: theme.colorScheme.onSurface.withOpacity(0.6),
                      ),
                    ),
                    SizedBox(height: 20),

                    TextFormField(
                      controller: _titleController,
                      decoration: InputDecoration(
                        labelText: 'Property Title',
                        labelStyle: TextStyle(color: theme.colorScheme.onSurface.withOpacity(0.7)),
                        enabledBorder: UnderlineInputBorder(
                          borderSide: BorderSide(color: theme.colorScheme.onSurface.withOpacity(0.3)),
                        ),
                        focusedBorder: UnderlineInputBorder(
                          borderSide: BorderSide(color: theme.colorScheme.primary),
                        ),
                      ),
                      style: TextStyle(color: theme.colorScheme.onSurface),
                      validator: (value) => value!.isEmpty ? 'Required' : null,
                    ),
                    TextFormField(
                      controller: _priceController,
                      decoration: const InputDecoration(labelText: 'Price (₦)'),
                      keyboardType: TextInputType.number,
                      validator: (value) {
                        if (value == null || value.isEmpty) return 'Required';
                        final digits = value.replaceAll(RegExp(r'[^0-9]'), '');
                        if (digits.isEmpty || num.tryParse(digits) == null) {
                          return 'Enter valid number';
                        }
                        return null;
                      },
                      onChanged: (value) {
                        _calculateCharges();
                      },
                    ),

                    const SizedBox(height: 16),
                    _buildChargesDisplay(),

                    Row(
                      children: [
                        Expanded(
                          child: TextFormField(
                            controller: _bedroomsController,
                            decoration: const InputDecoration(labelText: 'Bedrooms'),
                            keyboardType: TextInputType.number,
                            validator: (value) {
                              if (value == null || value.isEmpty) return 'Required';
                              if (int.tryParse(value) == null) return 'Enter valid number';
                              return null;
                            },
                          ),
                        ),
                        const SizedBox(width: 16),
                        Expanded(
                          child: TextFormField(
                            controller: _bathroomsController,
                            decoration: const InputDecoration(labelText: 'Bathrooms'),
                            keyboardType: TextInputType.number,
                            validator: (value) {
                              if (value == null || value.isEmpty) return 'Required';
                              if (int.tryParse(value) == null) return 'Enter valid number';
                              return null;
                            },
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),

                    TextFormField(
                      controller: _sizeController,
                      decoration: const InputDecoration(labelText: 'Property Size (sqm)'),
                      keyboardType: TextInputType.number,
                      validator: (value) {
                        if (value == null || value.isEmpty) return 'Required';
                        if (double.tryParse(value) == null) return 'Enter valid number';
                        return null;
                          },
                        ),
                    const SizedBox(height: 16),

                    DropdownButtonFormField<String>(
                      initialValue: _listingType,
                      items: const ['Sale', 'Rental', 'Pre Sale'].map((type) {
                        return DropdownMenuItem(
                          value: type,
                          child: Text(type),
                        );
                      }).toList(),
                      onChanged: (value) {
                        setState(() {
                          _listingType = value;
                          _calculateCharges();
                        });
                      },
                      decoration: const InputDecoration(labelText: 'Listing Type'),
                      validator: (value) => value == null ? 'Required' : null,
                    ),

                    const SizedBox(height: 16),
                    _buildTermsAgreement(),

                    const SizedBox(height: 16),
                    Text(
                      'Facilities',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: theme.colorScheme.onSurface,
                      ),
                    ),

                    const SizedBox(height: 8),
                    Text(
                      'Basic Amenities',
                      style: TextStyle(
                        fontSize: 14,
                        color: theme.colorScheme.onSurface.withOpacity(0.7),
                      ),
                    ),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        _buildFacilityChip('Air Conditioning', _hasAirConditioning, (value) {
                          setState(() => _hasAirConditioning = value);
                        }),
                        _buildFacilityChip('Furnished', _hasFurnished, (value) {
                          setState(() => _hasFurnished = value);
                        }),
                        _buildFacilityChip('Internet', _hasInternet, (value) {
                          setState(() => _hasInternet = value);
                        }),
                        _buildFacilityChip('Cable TV', _hasCableTV, (value) {
                          setState(() => _hasCableTV = value);
                        }),
                        _buildFacilityChip('Pet Friendly', _hasPetFriendly, (value) {
                          setState(() => _hasPetFriendly = value);
                        }),
                      ],
                    ),
                    _buildOthersTextField(
                      controller: _basicOthersController,
                      hintText: 'Other basic amenities',
                      onAdd: (text) {
                        if (text.isNotEmpty) {
                          final items = text.split(',').map((e) => e.trim()).where((e) => e.isNotEmpty).toList();
                          setState(() {
                            _customBasicAmenities.addAll(items);
                            _basicOthersController.clear();
                          });
                        }
                      },
                    ),
                    if (_customBasicAmenities.isNotEmpty) ...[
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 4,
                        runSpacing: 4,
                        children: _customBasicAmenities.map((amenity) {
                          return Chip(
                            label: Text(amenity),
                            deleteIcon: Icon(Icons.close, size: 14),
                            onDeleted: () {
                              setState(() {
                                _customBasicAmenities.remove(amenity);
                              });
                            },
                            backgroundColor: Colors.green[50],
                          );
                        }).toList(),
                      ),
                    ],
                    const SizedBox(height: 16),

                    Text(
                      'Outdoor & Recreational',
                      style: TextStyle(
                        fontSize: 14,
                        color: theme.colorScheme.onSurface.withOpacity(0.7),
                      ),
                    ),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        _buildFacilityChip('Swimming Pool', _hasSwimmingPool, (value) {
                          setState(() => _hasSwimmingPool = value);
                        }),
                        _buildFacilityChip('Garden', _hasGarden, (value) {
                          setState(() => _hasGarden = value);
                        }),
                        _buildFacilityChip('Balcony', _hasBalcony, (value) {
                          setState(() => _hasBalcony = value);
                        }),
                        _buildFacilityChip('Barbecue Area', _hasBarbecueArea, (value) {
                          setState(() => _hasBarbecueArea = value);
                        }),
                        _buildFacilityChip('Playground', _hasPlayground, (value) {
                          setState(() => _hasPlayground = value);
                        }),
                        _buildFacilityChip('Basketball Court', _hasBasketballCourt, (value) {
                          setState(() => _hasBasketballCourt = value);
                        }),
                        _buildFacilityChip('Tennis Court', _hasTennisCourt, (value) {
                          setState(() => _hasTennisCourt = value);
                        }),
                      ],
                    ),
                    _buildOthersTextField(
                      controller: _outdoorOthersController,
                      hintText: 'Other outdoor amenities',
                      onAdd: (text) {
                        if (text.isNotEmpty) {
                          final items = text.split(',').map((e) => e.trim()).where((e) => e.isNotEmpty).toList();
                          setState(() {
                            _customOutdoorAmenities.addAll(items);
                            _outdoorOthersController.clear();
                          });
                        }
                      },
                    ),
                    if (_customOutdoorAmenities.isNotEmpty) ...[
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 4,
                        runSpacing: 4,
                        children: _customOutdoorAmenities.map((amenity) {
                          return Chip(
                            label: Text(amenity),
                            deleteIcon: Icon(Icons.close, size: 14),
                            onDeleted: () {
                              setState(() {
                                _customOutdoorAmenities.remove(amenity);
                              });
                            },
                            backgroundColor: Colors.blue[50],
                          );
                        }).toList(),
                      ),
                    ],
                    const SizedBox(height: 16),

                    Text(
                      'Security & Parking',
                      style: TextStyle(
                        fontSize: 14,
                        color: theme.colorScheme.onSurface.withOpacity(0.7),
                      ),
                    ),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        _buildFacilityChip('Parking', _hasParking, (value) {
                          setState(() => _hasParking = value);
                        }),
                        _buildFacilityChip('Security', _hasSecurity, (value) {
                          setState(() => _hasSecurity = value);
                        }),
                        _buildFacilityChip('Elevator', _hasElevator, (value) {
                          setState(() => _hasElevator = value);
                        }),
                      ],
                    ),
                    _buildOthersTextField(
                      controller: _securityOthersController,
                      hintText: 'Other security amenities',
                      onAdd: (text) {
                        if (text.isNotEmpty) {
                          final items = text.split(',').map((e) => e.trim()).where((e) => e.isNotEmpty).toList();
                          setState(() {
                            _customSecurityAmenities.addAll(items);
                            _securityOthersController.clear();
                          });
                        }
                      },
                    ),
                    if (_customSecurityAmenities.isNotEmpty) ...[
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 4,
                        runSpacing: 4,
                        children: _customSecurityAmenities.map((amenity) {
                          return Chip(
                            label: Text(amenity),
                            deleteIcon: Icon(Icons.close, size: 14),
                            onDeleted: () {
                              setState(() {
                                _customSecurityAmenities.remove(amenity);
                              });
                            },
                            backgroundColor: Colors.orange[50],
                          );
                        }).toList(),
                      ),
                    ],
                    const SizedBox(height: 16),

                    Text(
                      'Additional Features',
                      style: TextStyle(
                        fontSize: 14,
                        color: theme.colorScheme.onSurface.withOpacity(0.7),
                      ),
                    ),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        _buildFacilityChip('Gym', _hasGym, (value) {
                          setState(() => _hasGym = value);
                        }),
                        _buildFacilityChip('Laundry', _hasLaundry, (value) {
                          setState(() => _hasLaundry = value);
                        }),
                        _buildFacilityChip('Spa', _hasSpa, (value) {
                          setState(() => _hasSpa = value);
                        }),
                        _buildFacilityChip('Business Center', _hasBusinessCenter, (value) {
                          setState(() => _hasBusinessCenter = value);
                        }),
                        _buildFacilityChip('Jacuzzi', _hasJacuzzi, (value) {
                          setState(() => _hasJacuzzi = value);
                        }),
                        _buildFacilityChip('Sauna', _hasSauna, (value) {
                          setState(() => _hasSauna = value);
                        }),
                      ],
                    ),
                    _buildOthersTextField(
                      controller: _additionalOthersController,
                      hintText: 'Other additional amenities',
                      onAdd: (text) {
                        if (text.isNotEmpty) {
                          final items = text.split(',').map((e) => e.trim()).where((e) => e.isNotEmpty).toList();
                          setState(() {
                            _customAdditionalAmenities.addAll(items);
                            _additionalOthersController.clear();
                          });
                        }
                      },
                    ),
                    if (_customAdditionalAmenities.isNotEmpty) ...[
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 4,
                        runSpacing: 4,
                        children: _customAdditionalAmenities.map((amenity) {
                          return Chip(
                            label: Text(amenity),
                            deleteIcon: Icon(Icons.close, size: 14),
                            onDeleted: () {
                              setState(() {
                                _customAdditionalAmenities.remove(amenity);
                              });
                            },
                            backgroundColor: Colors.purple[50],
                          );
                        }).toList(),
                      ),
                    ],
                    const SizedBox(height: 20),

                    TextFormField(
                      controller: _locationController,
                      decoration: const InputDecoration(labelText: 'Location'),
                      validator: (value) => value!.isEmpty ? 'Required' : null,
                    ),
                    TextFormField(
                      controller: _descriptionController,
                      decoration: const InputDecoration(labelText: 'Description'),
                      maxLines: 3,
                      validator: (value) => value!.isEmpty ? 'Required' : null,
                    ),
                    const SizedBox(height: 20),

                    ElevatedButton(
                      onPressed: _isSubmitting ? null : _submitListing,
                      style: ElevatedButton.styleFrom(
                        minimumSize: const Size(double.infinity, 50),
                      ),
                      child: _isSubmitting
                          ? const CircularProgressIndicator()
                          : const Text('Submit Listing'),
                    ),
                    SizedBox(height: bottomSafeInset + 12),
                  ],
                ),
              ),
            ),

            RefreshIndicator(
              onRefresh: _loadListings,
              child: _isLoadingListings
                  ? Center(child: CircularProgressIndicator())
                  : ListView(
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
                    child: Text(
                      'Only your own submissions are shown here.',
                      style: TextStyle(
                        fontSize: 12,
                        color: Colors.grey.shade600,
                        fontStyle: FontStyle.italic,
                      ),
                    ),
                  ),
                  if (_pendingListings.isEmpty && _approvedListings.isEmpty)
                    Padding(
                      padding: const EdgeInsets.all(32.0),
                      child: Column(
                        children: [
                          Icon(Icons.inbox, size: 64, color: Colors.grey),
                          SizedBox(height: 16),
                          Text(
                            'No properties found',
                            style: TextStyle(fontSize: 18, color: Colors.grey),
                          ),
                          SizedBox(height: 8),
                          Text(
                            'Your submitted properties will appear here',
                            textAlign: TextAlign.center,
                            style: TextStyle(color: Colors.grey),
                          ),
                          SizedBox(height: 16),
                          ElevatedButton(
                            onPressed: _loadListings,
                            child: Text('Refresh Listings'),
                          ),
                          SizedBox(height: 8),
                          Text(
                            'User ID: Not available (Supabase migrated to FastAPI)',
                            // 'User ID: ${Supabase.instance.client.auth.currentUser?.id ?? "Not logged in"}',
                            style: TextStyle(fontSize: 10, color: Colors.grey),
                            textAlign: TextAlign.center,
                          ),
                        ],
                      ),
                    )
                  else ...[
                    if (_pendingListings.isNotEmpty)
                      Padding(
                        padding: const EdgeInsets.all(16.0),
                        child: Text(
                          'Pending Approval (${_pendingListings.length})',
                          style: Theme.of(context).textTheme.titleMedium,
                        ),
                      ),
                    ..._pendingListings.map((listing) => _buildListingCard(listing, true)),

                    if (_approvedListings.isNotEmpty)
                      Padding(
                        padding: const EdgeInsets.all(16.0),
                        child: Text(
                          'Approved Listings (${_approvedListings.length})',
                          style: Theme.of(context).textTheme.titleMedium,
                        ),
                      ),
                    ..._approvedListings.map((listing) => _buildListingCard(listing, false)),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildChargesDisplay() {
    if (_priceController.text.isEmpty || _listingType == null) {
      return Container();
    }

    final basePrice = _parsePrice(_priceController.text);
    final serviceChargePercentage = _getServiceChargePercentage();
    final houseriteCharges = basePrice * (serviceChargePercentage / 100);
    final totalAmount = basePrice + houseriteCharges;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.grey.shade50,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: Colors.grey.shade300),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'HouseRite Charges Breakdown',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.bold,
              color: Colors.grey.shade800,
            ),
          ),
          const SizedBox(height: 12),
          _buildChargeRow('Your Asking Price:', basePrice),
          _buildChargeRow(
            'HouseRite Service Charge (${serviceChargePercentage.toInt()}%):',
            houseriteCharges,
            isCharge: true,
          ),
          const Divider(height: 20),
          _buildChargeRow('Total Displayed Price:', totalAmount, isTotal: true),
          const SizedBox(height: 8),
          Text(
            _getChargeDescription(),
            style: TextStyle(
              fontSize: 12,
              color: Colors.grey.shade600,
              fontStyle: FontStyle.italic,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildChargeRow(String label, double amount, {bool isCharge = false, bool isTotal = false}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: TextStyle(
              fontSize: 14,
              color: Colors.grey.shade700,
              fontWeight: isTotal ? FontWeight.bold : FontWeight.normal,
            ),
          ),
          Text(
            '₦${NumberFormat('#,##0').format(amount)}',
            style: TextStyle(
              fontSize: isTotal ? 16 : 14,
              fontWeight: isTotal ? FontWeight.bold : FontWeight.normal,
              color: isCharge ? Colors.orange.shade800 : (isTotal ? Colors.green.shade800 : Colors.grey.shade800),
            ),
          ),
        ],
      ),
    );
  }

  String _getChargeDescription() {
    switch (_listingType) {
      case 'Rental':
        return 'Note: 10% of annual rent is charged as HouseRite service fee for rental properties.';
      case 'Sale':
      case 'Pre Sale':
        return 'Note: 5% of sale price is charged as HouseRite service fee for property sales.';
      default:
        return 'Select a listing type to see charges';
    }
  }

  void _calculateCharges() {
    if (_priceController.text.isNotEmpty && _listingType != null) {
      final basePrice = _parsePrice(_priceController.text);
      final serviceChargePercentage = _getServiceChargePercentage();

      setState(() {
        _serviceChargePercentage = serviceChargePercentage;
        _houseriteCharges = basePrice * (serviceChargePercentage / 100);
        _totalAmountWithCharges = basePrice + (_houseriteCharges ?? 0);
      });
    }
  }

  Widget _buildTermsAgreement() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Checkbox(
              value: _agreeToTerms,
              onChanged: (value) {
                setState(() {
                  _agreeToTerms = value ?? false;
                });
              },
            ),
            Expanded(
              child: GestureDetector(
                onTap: () {
                  _showTermsDialog();
                },
                child: Text(
                  'I agree to HouseRite Terms & Service Charges',
                  style: TextStyle(
                    fontSize: 14,
                    color: _agreeToTerms ? Colors.green.shade800 : Colors.grey.shade700,
                    decoration: TextDecoration.underline,
                  ),
                ),
              ),
            ),
          ],
        ),
        if (_priceController.text.isNotEmpty && _listingType != null && !_agreeToTerms)
          Padding(
            padding: const EdgeInsets.only(left: 40, top: 4),
            child: Text(
              'You must agree to proceed',
              style: TextStyle(
                fontSize: 12,
                color: Colors.red.shade600,
              ),
            ),
          ),
      ],
    );
  }

  Future<void> _showTermsDialog() async {
    final percentage = _listingType == 'Rental' ? '10%' : '5%';
    final chargeType = _listingType == 'Rental' ? 'annual rent' : 'sale price';

    await showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('HouseRite Service Charges Terms'),
        content: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'By publishing your property on HouseRite, you agree to:',
                style: TextStyle(fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 12),
              Text('1. HouseRite will charge $percentage of the $chargeType as service fee.'),
              const SizedBox(height: 8),
              Text('2. The total amount displayed will include this service charge.'),
              const SizedBox(height: 8),
              Text('3. Payment will be processed upon successful transaction.'),
              const SizedBox(height: 8),
              Text('4. Charges are non-refundable once the property is published.'),
              const SizedBox(height: 16),
              if (_priceController.text.isNotEmpty && _listingType != null)
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.grey.shade100,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Column(
                    children: [
                      Text(
                        'For your ${_listingType!.toLowerCase()}:',
                        style: TextStyle(fontWeight: FontWeight.bold),
                      ),
                      const SizedBox(height: 8),
                      Text('Your Price: ₦${NumberFormat('#,##0').format(_parsePrice(_priceController.text))}'),
                      Text('HouseRite Fee: ₦${NumberFormat('#,##0').format(_houseriteCharges ?? 0)}'),
                      Text('Total Displayed: ₦${NumberFormat('#,##0').format(_totalAmountWithCharges ?? 0)}'),
                    ],
                  ),
                ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text('Close'),
          ),
          if (!_agreeToTerms)
            ElevatedButton(
              onPressed: () {
                setState(() {
                  _agreeToTerms = true;
                });
                Navigator.pop(context);
              },
              child: Text('I Agree'),
            ),
        ],
      ),
    );
  }

  Widget _buildOthersTextField({
    required TextEditingController controller,
    required String hintText,
    required Function(String) onAdd,
  }) {
    return Padding(
      padding: const EdgeInsets.only(top: 8.0),
      child: Row(
        children: [
          Expanded(
            child: TextField(
              controller: controller,
              decoration: InputDecoration(
                hintText: hintText,
                border: OutlineInputBorder(),
                contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              ),
              onSubmitted: onAdd,
            ),
          ),
          const SizedBox(width: 8),
          IconButton(
            icon: Icon(Icons.add_circle, color: Theme.of(context).colorScheme.primary),
            onPressed: () {
              onAdd(controller.text);
            },
          ),
        ],
      ),
    );
  }

  Widget _buildFacilityChip(String label, bool isSelected, Function(bool) onChanged) {
    return FilterChip(
      label: Text(label),
      selected: isSelected,
      onSelected: onChanged,
      checkmarkColor: Colors.white,
      selectedColor: Theme.of(context).colorScheme.primary,
      labelStyle: TextStyle(
        color: isSelected ? Colors.white : Colors.black,
      ),
    );
  }

  Widget _buildListingCard(Map<String, dynamic> listing, bool isPending) {
    final listingId = listing['id']?.toString() ?? listing['uid']?.toString() ?? '';
    final isTemporary = listingId.startsWith('temp_');

    final shortId = isTemporary
        ? 'TEMP'
      : (listingId.length >= 4 ? listingId.substring(0, 4).toUpperCase() : listingId.toUpperCase());

    final imageUrls = (listing['image_urls'] as List<dynamic>?)
        ?.cast<String>()
        .where((url) => url.isNotEmpty) // Filter out empty strings
        .toList() ?? [];

    final amenities = (listing['amenities'] as List<dynamic>?)?.cast<String>() ?? [];

    // Get the price with charges included
    final basePrice = (listing['price'] as num?)?.toDouble() ?? 0;
    final totalPriceWithCharges = (listing['total_price'] as num?)?.toDouble() ?? basePrice;
    final houseriteCharges = (listing['houserite_charges'] as num?)?.toDouble() ?? 0;
    final servicePercentage = (listing['service_charge_percentage'] as num?)?.toDouble() ?? 0;

    final status = (listing['status'] ?? '').toString().toLowerCase();

    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              height: 180,
              width: double.infinity,
              decoration: BoxDecoration(
                color: Colors.grey.shade200,
                borderRadius: BorderRadius.circular(8),
              ),
              child: isTemporary
                  ? Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(Icons.upload, size: 40, color: Colors.grey.shade600),
                    SizedBox(height: 8),
                    Text('Uploading Images...', style: TextStyle(color: Colors.grey.shade600)),
                  ],
                ),
              )
                  : (imageUrls.isNotEmpty
                  ? Image(
                image: NetworkImage(imageUrls[0]),
                fit: BoxFit.cover,
                errorBuilder: (context, error, stackTrace) {
                  print('❌ Error loading image: $error');
                  return Icon(Icons.broken_image);
                },
                loadingBuilder: (context, child, loadingProgress) {
                  if (loadingProgress == null) return child;
                  return Center(child: CircularProgressIndicator());
                },
              )
                  : Center(child: Icon(Icons.home, size: 40, color: Colors.grey.shade400))),
            ),

            const SizedBox(height: 12),
            Text(
              listing['title'] ?? 'Untitled',
              style: TextStyle(
                fontWeight: FontWeight.bold,
                fontSize: 18,
              ),
            ),
            Text(
              'ID: $shortId${isTemporary ? ' (Uploading...)' : ''}',
              style: TextStyle(
                color: isTemporary ? Colors.orange : Colors.grey.shade600,
                fontSize: 12,
              ),
            ),
            const SizedBox(height: 8),

            // Display total price with charges included
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Price: ₦${NumberFormat('#,##0').format(totalPriceWithCharges)}',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: Colors.green.shade800,
                  ),
                ),
                if (!isTemporary && houseriteCharges > 0)
                  Text(
                    'Includes ₦${NumberFormat('#,##0').format(houseriteCharges)} (${(servicePercentage * 100).toInt()}%) HouseRite service fee',
                    style: TextStyle(
                      fontSize: 11,
                      color: Colors.grey.shade600,
                      fontStyle: FontStyle.italic,
                    ),
                  ),
              ],
            ),

            Text('${listing['bedrooms']} beds • ${listing['bathrooms']} baths'),
            Text('Size: ${listing['size'] ?? 0} sqm'),
            Text('Location: ${listing['location']}'),

            if (amenities.isNotEmpty) ...[
              const SizedBox(height: 8),
              Text(
                'Amenities:',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: Colors.grey.shade700,
                ),
              ),
              const SizedBox(height: 4),
              Wrap(
                spacing: 4,
                runSpacing: 4,
                children: amenities
                    .map((amenity) => Chip(
                  label: Text(amenity),
                  backgroundColor: Colors.blue.shade50,
                  labelStyle: TextStyle(fontSize: 10),
                ))
                    .toList(),
              ),
              const SizedBox(height: 8),
            ],

            const SizedBox(height: 12),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Chip(
                  label: Text(isTemporary ? 'Uploading...' : (isPending ? 'Pending' : 'Approved')),
                  backgroundColor: isTemporary
                      ? Colors.blue.shade100
                      : (isPending ? Colors.orange.shade100 : Colors.green.shade100),
                ),
                if (!isTemporary) ...[
                  // Mark as Sold button for approved listings that are not sold
                  if (!isPending && status != 'sold')
                    Tooltip(
                      message: 'Mark as Sold',
                      child: Container(
                        width: 40,
                        height: 40,
                        decoration: BoxDecoration(
                          color: Colors.blue.shade50,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: IconButton(
                          icon: Icon(Icons.check_circle_rounded, color: Colors.lightGreen.shade700),
                          iconSize: 24,
                          padding: EdgeInsets.zero,
                          splashRadius: 22,
                          onPressed: () async {
                            final confirm = await showDialog<bool>(
                              context: context,
                              builder: (context) => AlertDialog(
                                title: const Text('Mark as Sold'),
                                content: const Text('Are you sure you want to mark this listing as SOLD?'),
                                actions: [
                                  TextButton(
                                    onPressed: () => Navigator.pop(context, false),
                                    child: const Text('Cancel'),
                                  ),
                                  TextButton(
                                    onPressed: () => Navigator.pop(context, true),
                                    style: TextButton.styleFrom(
                                      foregroundColor: Theme.of(context).colorScheme.primary,
                                    ),
                                    child: const Text('Mark as Sold'),
                                  ),
                                ],
                              ),
                            );
                            if (confirm == true) {
                              await _markListingAsSold(listingId);
                            }
                          },
                        ),
                      ),
                    ),
                  IconButton(
                    icon: Icon(Icons.delete, color: Theme.of(context).colorScheme.error),
                    onPressed: () async {
                      final confirm = await showDialog<bool>(
                        context: context,
                        builder: (context) => AlertDialog(
                          title: const Text('Confirm Delete'),
                          content: const Text('Are you sure you want to delete this listing?'),
                          actions: [
                            TextButton(
                              onPressed: () => Navigator.pop(context, false),
                              child: const Text('Cancel'),
                            ),
                            TextButton(
                              onPressed: () => Navigator.pop(context, true),
                              style: TextButton.styleFrom(
                                foregroundColor: Theme.of(context).colorScheme.error,
                              ),
                              child: const Text('Delete'),
                            ),
                          ],
                        ),
                      );
                      if (confirm == true) {
                        await _deleteListing(listingId, isPending);
                      }
                    },
                  ),
                ],

              ],
            ),
          ],
        ),
      ),
    );
  }
}