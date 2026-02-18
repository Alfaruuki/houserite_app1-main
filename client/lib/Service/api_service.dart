import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

class ApiService {
  // Production Cloud Run URL
  static const String baseUrl = 'https://houseapp-871194659701.europe-west1.run.app';
  
  // Local development (uncomment to test locally)
  // static const String baseUrl = 'http://localhost:8000'; // For web and iOS simulator
  // static const String baseUrl = 'http://10.0.2.2:8000'; // For Android emulator
  
  static final _secureStorage = FlutterSecureStorage();
  static bool _isRefreshing = false;
  
  static Future<String?> _getAccessToken() async {
    return await _secureStorage.read(key: 'auth_token');
  }
  
  static Future<String?> _getRefreshToken() async {
    return await _secureStorage.read(key: 'refresh_token');
  }
  
  static Future<void> _saveAccessToken(String token) async {
    await _secureStorage.write(key: 'auth_token', value: token);
  }
  
  // Refresh token if it's about to expire (checks if within 5 minutes of expiry)
  static Future<String?> _refreshTokenIfNeeded() async {
    if (_isRefreshing) {
      // Wait if already refreshing to avoid multiple simultaneous refresh calls
      await Future.delayed(const Duration(milliseconds: 500));
      return await _getAccessToken();
    }
    
    try {
      final token = await _getAccessToken();
      if (token == null) return null;
      
      // Decode token to check expiry (JWT format: header.payload.signature)
      final parts = token.split('.');
      if (parts.length != 3) return token;
      
      // Decode payload
      final payload = utf8.decode(base64Url.decode(base64Url.normalize(parts[1])));
      final decodedToken = jsonDecode(payload);
      final expiryTime = DateTime.fromMillisecondsSinceEpoch(decodedToken['exp'] * 1000);
      
      // If token expires within 5 minutes, refresh it
      if (DateTime.now().add(const Duration(minutes: 5)).isAfter(expiryTime)) {
        final refreshToken = await _getRefreshToken();
        if (refreshToken == null) return token;
        
        _isRefreshing = true;
        try {
          final response = await http.post(
            Uri.parse('$baseUrl/api/v1/auth/refresh'),
            headers: {
              'Content-Type': 'application/json',
            },
            body: jsonEncode({
              'refresh_token': refreshToken,
            }),
          );
          
          if (response.statusCode == 200) {
            final data = jsonDecode(response.body);
            final newToken = data['access_token'];
            await _saveAccessToken(newToken);
            return newToken;
          }
        } finally {
          _isRefreshing = false;
        }
      }
      
      return token;
    } catch (e) {
      print('Error refreshing token: $e');
      return await _getAccessToken();
    }
  }
  
  static Future<Map<String, String>> getHeaders({String? token}) async {
    Map<String, String> headers = {
      'Content-Type': 'application/json',
    };
    
    if (token != null) {
      headers['Authorization'] = 'Bearer $token';
    } else {
      // Only try to refresh if a token exists
      final existingToken = await _getAccessToken();
      if (existingToken != null) {
        // Try to get and refresh token automatically
        final accessToken = await _refreshTokenIfNeeded();
        if (accessToken != null) {
          headers['Authorization'] = 'Bearer $accessToken';
        }
      }
    }
    
    return headers;
  }
  
  // SIGNUP
  static Future<Map<String, dynamic>> signup({
    required String email,
    required String password,
    required String firstName,
    required String lastName,
    required String userType,
    String? address,
    String? city,
    String? state,
    String? phoneNumber,
    String? dateOfBirth,
  }) async {
    try {
      // Build body excluding null values
      Map<String, dynamic> bodyData = {
        'email': email,
        'password': password,
        'first_name': firstName,
        'last_name': lastName,
        'user_type': userType,
      };
      
      // Only add optional fields if they have values
      if (address != null && address.isNotEmpty) bodyData['address'] = address;
      if (city != null && city.isNotEmpty) bodyData['city'] = city;
      if (state != null && state.isNotEmpty) bodyData['state'] = state;
      if (phoneNumber != null && phoneNumber.isNotEmpty) bodyData['phone_number'] = phoneNumber;
      if (dateOfBirth != null && dateOfBirth.isNotEmpty) bodyData['date_of_birth'] = dateOfBirth;
      
      final response = await http.post(
        Uri.parse('$baseUrl/api/v1/auth/signup'),
        headers: await getHeaders(),
        body: jsonEncode(bodyData),
      );
      
      return _handleResponse(response);
    } catch (e) {
      throw Exception('Network error: $e');
    }
  }
  
  // LOGIN
  static Future<Map<String, dynamic>> login({
    required String email,
    required String password,
  }) async {
    try {
      final response = await http.post(
        Uri.parse('$baseUrl/api/v1/auth/login'),
        headers: {
          'Content-Type': 'application/x-www-form-urlencoded',
        },
        body: 'username=$email&password=$password',
      );
      
      return _handleResponse(response);
    } catch (e) {
      throw Exception('Network error: $e');
    }
  }

  // REFRESH TOKEN
  static Future<Map<String, dynamic>> refreshToken({
    required String refreshToken,
  }) async {
    try {
      final response = await http.post(
        Uri.parse('$baseUrl/api/v1/auth/refresh'),
        headers: {
          'Content-Type': 'application/json',
        },
        body: jsonEncode({
          'refresh_token': refreshToken,
        }),
      );
      
      return _handleResponse(response);
    } catch (e) {
      throw Exception('Network error: $e');
    }
  }
  
  // VERIFY SIGNUP OTP
  static Future<Map<String, dynamic>> verifySignupOtp({
    required String email,
    required String otpCode,
  }) async {
    try {
      final response = await http.post(
        Uri.parse('$baseUrl/api/v1/auth/verify-signup-otp'),
        headers: await getHeaders(),
        body: jsonEncode({
          'email': email,
          'otp_code': otpCode,
        }),
      );
      
      return _handleResponse(response);
    } catch (e) {
      throw Exception('Network error: $e');
    }
  }

  // RESEND SIGNUP OTP
  static Future<Map<String, dynamic>> resendSignupOtp({
    required String email,
  }) async {
    try {
      final response = await http.post(
        Uri.parse('$baseUrl/api/v1/auth/resend-signup-otp'),
        headers: await getHeaders(),
        body: jsonEncode({'email': email}),
      );
      
      return _handleResponse(response);
    } catch (e) {
      throw Exception('Network error: $e');
    }
  }
  
  // COMPLETE SIGNUP VERIFICATION
  static Future<Map<String, dynamic>> completeSignupVerification({
    required String verificationToken,
  }) async {
    try {
      final response = await http.post(
        Uri.parse('$baseUrl/api/v1/auth/complete-signup-verification'),
        headers: await getHeaders(),
        body: jsonEncode({
          'verification_token': verificationToken,
        }),
      );
      
      return _handleResponse(response);
    } catch (e) {
      throw Exception('Network error: $e');
    }
  }
  
  // FORGOT PASSWORD
  static Future<Map<String, dynamic>> forgotPassword({
    required String email,
  }) async {
    try {
      final response = await http.post(
        Uri.parse('$baseUrl/api/v1/auth/forgot-password'),
        headers: await getHeaders(),
        body: jsonEncode({'email': email}),
      );
      
      return _handleResponse(response);
    } catch (e) {
      throw Exception('Network error: $e');
    }
  }
  
  // VERIFY OTP
  static Future<Map<String, dynamic>> verifyOtp({
    required String email,
    required String otpCode,
  }) async {
    try {
      final response = await http.post(
        Uri.parse('$baseUrl/api/v1/auth/verify-otp'),
        headers: await getHeaders(),
        body: jsonEncode({
          'email': email,
          'otp_code': otpCode,
        }),
      );
      
      return _handleResponse(response);
    } catch (e) {
      throw Exception('Network error: $e');
    }
  }
  
  // RESET PASSWORD
  static Future<Map<String, dynamic>> resetPassword({
    required String resetToken,
    required String newPassword,
  }) async {
    try {
      final response = await http.post(
        Uri.parse('$baseUrl/api/v1/auth/reset-password'),
        headers: await getHeaders(),
        body: jsonEncode({
          'token': resetToken,
          'new_password': newPassword,
        }),
      );
      
      return _handleResponse(response);
    } catch (e) {
      throw Exception('Network error: $e');
    }
  }
  
  // GET ALL PROPERTIES (with optional filtering)
  static Future<List<Map<String, dynamic>>> getProperties({
    int skip = 0,
    int limit = 20,
    String? status,
    String? listingType,
    double? minPrice,
    double? maxPrice,
    String? location,
    String? search,
    String? token,
  }) async {
    try {
      Map<String, String> queryParams = {
        'skip': skip.toString(),
        'limit': limit.toString(),
      };
      
      if (status != null) queryParams['status'] = status;
      if (listingType != null) queryParams['listing_type'] = listingType;
      if (minPrice != null) queryParams['min_price'] = minPrice.toString();
      if (maxPrice != null) queryParams['max_price'] = maxPrice.toString();
      if (location != null) queryParams['location'] = location;
      if (search != null) queryParams['search'] = search;
      
      final uri = Uri.parse('$baseUrl/api/v1/properties').replace(queryParameters: queryParams);
      
      final response = await http.get(
        uri,
        headers: await getHeaders(token: token),
      );
      
      if (response.statusCode >= 200 && response.statusCode < 300) {
        final dynamic data = jsonDecode(response.body);
        
        // Handle both list and single object responses
        if (data is List) {
          return List<Map<String, dynamic>>.from(
            data.map((item) => item is Map ? Map<String, dynamic>.from(item) : {})
          );
        } else if (data is Map) {
          return [Map<String, dynamic>.from(data)];
        } else {
          debugPrint('Unexpected response type: ${data.runtimeType}');
          return [];
        }
      } else {
        try {
          final errorData = jsonDecode(response.body);
          throw Exception(errorData['detail'] ?? 'Failed to fetch properties');
        } catch (e) {
          throw Exception('Failed to fetch properties with status ${response.statusCode}');
        }
      }
    } catch (e) {
      debugPrint('Error in getProperties: $e');
      throw Exception('Failed to fetch properties: $e');
    }
  }
  
  // GET SINGLE PROPERTY
  static Future<Map<String, dynamic>> getProperty({
    required String propertyId,
    String? token,
  }) async {
    try {
      final response = await http.get(
        Uri.parse('$baseUrl/api/v1/properties/$propertyId'),
        headers: await getHeaders(token: token),
      );
      
      return _handleResponse(response);
    } catch (e) {
      throw Exception('Failed to fetch property: $e');
    }
  }
  
  // INCREMENT PROPERTY VIEWS
  static Future<Map<String, dynamic>> incrementPropertyViews({
    required String propertyId,
  }) async {
    try {
      final response = await http.post(
        Uri.parse('$baseUrl/api/v1/properties/$propertyId/views'),
        headers: await getHeaders(),
      );
      
      return _handleResponse(response);
    } catch (e) {
      throw Exception('Failed to increment views: $e');
    }
  }
  
  // CREATE PROPERTY
  static Future<Map<String, dynamic>> createProperty({
    required String title,
    required String location,
    required String listingType,
    required double price,
    String? description,
    double? size,
    int? bedrooms,
    int? bathrooms,
    List<String>? amenities,
    List<String>? imageUrls,
    double? houseriteCharges,
    double? serviceChargePercentage,
    required String token,
  }) async {
    try {
      Map<String, dynamic> bodyData = {
        'title': title,
        'location': location,
        'listing_type': listingType,
        'price': price,
      };
      
      if (description != null) bodyData['description'] = description;
      if (size != null) bodyData['size'] = size;
      if (bedrooms != null) bodyData['bedrooms'] = bedrooms;
      if (bathrooms != null) bodyData['bathrooms'] = bathrooms;
      if (amenities != null && amenities.isNotEmpty) bodyData['amenities'] = amenities;
      if (imageUrls != null && imageUrls.isNotEmpty) bodyData['image_urls'] = imageUrls;
      if (houseriteCharges != null) bodyData['houserite_charges'] = houseriteCharges;
      if (serviceChargePercentage != null) bodyData['service_charge_percentage'] = serviceChargePercentage;
      
      final response = await http.post(
        Uri.parse('$baseUrl/api/v1/properties'),
        headers: await getHeaders(token: token),
        body: jsonEncode(bodyData),
      );
      
      return _handleResponse(response);
    } catch (e) {
      throw Exception('Failed to create property: $e');
    }
  }
  
  // GET CURRENT USER PROFILE
  static Future<Map<String, dynamic>> getCurrentUser({
    required String token,
  }) async {
    try {
      final response = await http.get(
        Uri.parse('$baseUrl/api/v1/auth/me'),
        headers: await getHeaders(token: token),
      );
      
      return _handleResponse(response);
    } catch (e) {
      throw Exception('Failed to fetch user profile: $e');
    }
  }

  // GET ALL USERS (Admin only)
  static Future<List<Map<String, dynamic>>> getUsers({
    required String token,
  }) async {
    try {
      final response = await http.get(
        Uri.parse('$baseUrl/api/v1/users'),
        headers: await getHeaders(token: token),
      );
      
      if (response.statusCode == 200) {
        List<dynamic> jsonData = jsonDecode(response.body);
        return List<Map<String, dynamic>>.from(jsonData.map((item) => item as Map<String, dynamic>));
      } else if (response.statusCode == 403) {
        throw Exception('Unauthorized: Only admins can view users');
      } else {
        throw Exception('Failed to fetch users');
      }
    } catch (e) {
      throw Exception('Failed to fetch users: $e');
    }
  }
  
  // GET ALL JOBS
  static Future<List<Map<String, dynamic>>> getJobs({
    required String token,
    int skip = 0,
    int limit = 20,
  }) async {
    try {
      final response = await http.get(
        Uri.parse('$baseUrl/api/v1/careers/jobs?skip=$skip&limit=$limit'),
        headers: await getHeaders(token: token),
      );
      
      if (response.statusCode == 200) {
        List<dynamic> jsonData = jsonDecode(response.body);
        return List<Map<String, dynamic>>.from(jsonData.map((item) => item as Map<String, dynamic>));
      } else {
        throw Exception('Failed to fetch jobs');
      }
    } catch (e) {
      throw Exception('Failed to fetch jobs: $e');
    }
  }

  // GET ALL INTERNSHIPS
  static Future<List<Map<String, dynamic>>> getInternships({
    required String token,
    int skip = 0,
    int limit = 20,
  }) async {
    try {
      final response = await http.get(
        Uri.parse('$baseUrl/api/v1/careers/internships?skip=$skip&limit=$limit'),
        headers: await getHeaders(token: token),
      );
      
      if (response.statusCode == 200) {
        List<dynamic> jsonData = jsonDecode(response.body);
        return List<Map<String, dynamic>>.from(jsonData.map((item) => item as Map<String, dynamic>));
      } else {
        throw Exception('Failed to fetch internships');
      }
    } catch (e) {
      throw Exception('Failed to fetch internships: $e');
    }
  }

  // GET SINGLE CAREER
  static Future<Map<String, dynamic>> getCareer({
    required String token,
    required String careerId,
  }) async {
    try {
      final response = await http.get(
        Uri.parse('$baseUrl/api/v1/careers/$careerId'),
        headers: await getHeaders(token: token),
      );
      
      return _handleResponse(response);
    } catch (e) {
      throw Exception('Failed to fetch career details: $e');
    }
  }

  // GET BANK DETAILS (Mock endpoint - can be replaced with real endpoint)
  static Future<Map<String, dynamic>> getBankDetails({
    String? token,
  }) async {
    try {
      // For now, return mock bank details
      // Later, create a real endpoint: /api/v1/admin/bank-details
      return {
        'bank_name': 'Jaiz Bank',
        'account_number': '1234 5678 9012 3456',
        'account_name': 'Houserite Ltd',
      };
    } catch (e) {
      throw Exception('Failed to fetch bank details: $e');
    }
  }
  
  // UPDATE PROFILE PICTURE URL
  static Future<Map<String, dynamic>> updateProfilePicture({
    required String pictureUrl,
    required String token,
  }) async {
    try {
      final response = await http.put(
        Uri.parse('$baseUrl/api/v1/auth/me/profile-picture'),
        headers: await getHeaders(token: token),
        body: jsonEncode({'picture_url': pictureUrl}),
      );
      
      return _handleResponse(response);
    } catch (e) {
      throw Exception('Failed to update profile picture: $e');
    }
  }

  // APPROVE PROPERTY (Admin only)
  static Future<Map<String, dynamic>> approveProperty({
    required String propertyId,
    required String token,
  }) async {
    try {
      final response = await http.put(
        Uri.parse('$baseUrl/api/v1/properties/$propertyId/approve'),
        headers: await getHeaders(token: token),
      );
      
      debugPrint('✅ Approve Response Status: ${response.statusCode}');
      debugPrint('✅ Approve Response Body: ${response.body}');
      
      return _handleResponse(response);
    } catch (e) {
      debugPrint('❌ Approve Error: $e');
      throw Exception('Failed to approve property: $e');
    }
  }

  // REJECT PROPERTY (Admin only)
  static Future<Map<String, dynamic>> rejectProperty({
    required String propertyId,
    String? reason,
    required String token,
  }) async {
    try {
      final uri = Uri.parse('$baseUrl/api/v1/properties/$propertyId/reject');
      final uriWithParams = reason != null 
          ? uri.replace(queryParameters: {'reason': reason})
          : uri;
      
      final response = await http.put(
        uriWithParams,
        headers: await getHeaders(token: token),
      );
      
      return _handleResponse(response);
    } catch (e) {
      throw Exception('Failed to reject property: $e');
    }
  }

  // UPDATE PROPERTY
  static Future<Map<String, dynamic>> updateProperty({
    required String propertyId,
    required Map<String, dynamic> propertyUpdate,
    required String token,
  }) async {
    try {
      final response = await http.put(
        Uri.parse('$baseUrl/api/v1/properties/$propertyId'),
        headers: await getHeaders(token: token),
        body: jsonEncode(propertyUpdate),
      );
      
      return _handleResponse(response);
    } catch (e) {
      throw Exception('Failed to update property: $e');
    }
  }

  // DELETE PROPERTY
  static Future<void> deleteProperty({
    required String propertyId,
    required String token,
  }) async {
    try {
      final response = await http.delete(
        Uri.parse('$baseUrl/api/v1/properties/$propertyId'),
        headers: await getHeaders(token: token),
      );
      
      if (response.statusCode < 200 || response.statusCode >= 300) {
        final data = jsonDecode(response.body);
        throw Exception(data['detail'] ?? 'Failed to delete property');
      }
    } catch (e) {
      throw Exception('Failed to delete property: $e');
    }
  }

  // UPLOAD IMAGE
  static Future<String> uploadImage({
    required List<int> imageBytes,
    required String fileName,
    String? token,
  }) async {
    try {
      debugPrint('📸 Uploading image: $fileName (${imageBytes.length} bytes)');
      
      // Create multipart request
      final request = http.MultipartRequest(
        'POST',
        Uri.parse('$baseUrl/api/v1/images/upload'),
      );
      
      // Add file
      request.files.add(
        http.MultipartFile.fromBytes(
          'file',
          imageBytes,
          filename: fileName,
        ),
      );
      
      // Add token if available
      if (token != null) {
        request.headers['Authorization'] = 'Bearer $token';
      }
      
      // Send request
      final response = await request.send();
      final responseBody = await response.stream.bytesToString();
      
      if (response.statusCode >= 200 && response.statusCode < 300) {
        final data = jsonDecode(responseBody);
        var imageUrl = data['url'] as String;
        
        // Ensure full URL for CachedNetworkImage
        if (imageUrl.startsWith('/')) {
          imageUrl = '$baseUrl$imageUrl';
        }
        
        debugPrint('✅ Image uploaded successfully: $imageUrl');
        return imageUrl;
      } else {
        final errorData = jsonDecode(responseBody);
        throw Exception(errorData['detail'] ?? 'Failed to upload image');
      }
    } catch (e) {
      debugPrint('❌ Error uploading image: $e');
      throw Exception('Failed to upload image: $e');
    }
  }
  
  // CREATE JOB
  static Future<Map<String, dynamic>> createJob({
    required String title,
    required String description,
    required String location,
    String? jobType,
    String? salaryRange,
    List<String>? requirements,
    required String token,
  }) async {
    try {
      final response = await http.post(
        Uri.parse('$baseUrl/api/v1/careers/jobs'),
        headers: await getHeaders(token: token),
        body: jsonEncode({
          'title': title,
          'description': description,
          'location': location,
          'job_type': jobType ?? 'Full-time',
          'salary_range': salaryRange,
          'requirements': requirements ?? [],
          'type': 'job',
        }),
      );
      
      return _handleResponse(response);
    } catch (e) {
      throw Exception('Failed to create job: $e');
    }
  }

  // CREATE INTERNSHIP
  static Future<Map<String, dynamic>> createInternship({
    required String title,
    required String description,
    required String location,
    String? duration,
    String? stipend,
    List<String>? requirements,
    required String token,
  }) async {
    try {
      final response = await http.post(
        Uri.parse('$baseUrl/api/v1/careers/internships'),
        headers: await getHeaders(token: token),
        body: jsonEncode({
          'title': title,
          'description': description,
          'location': location,
          'duration': duration,
          'stipend': stipend,
          'requirements': requirements ?? [],
          'type': 'internship',
        }),
      );
      
      return _handleResponse(response);
    } catch (e) {
      throw Exception('Failed to create internship: $e');
    }
  }

  // UPDATE CAREER
  static Future<Map<String, dynamic>> updateCareer({
    required String careerId,
    required Map<String, dynamic> updateData,
    required String token,
  }) async {
    try {
      final response = await http.put(
        Uri.parse('$baseUrl/api/v1/careers/$careerId'),
        headers: await getHeaders(token: token),
        body: jsonEncode(updateData),
      );
      
      return _handleResponse(response);
    } catch (e) {
      throw Exception('Failed to update career: $e');
    }
  }

  // DELETE CAREER
  static Future<void> deleteCareer({
    required String careerId,
    required String token,
  }) async {
    try {
      final response = await http.delete(
        Uri.parse('$baseUrl/api/v1/careers/$careerId'),
        headers: await getHeaders(token: token),
      );
      
      if (response.statusCode < 200 || response.statusCode >= 300) {
        final data = jsonDecode(response.body);
        throw Exception(data['detail'] ?? 'Failed to delete career');
      }
    } catch (e) {
      throw Exception('Failed to delete career: $e');
    }
  }
  
  // Helper method to handle responses
  static Map<String, dynamic> _handleResponse(http.Response response) {
    final data = jsonDecode(response.body);
    
    if (response.statusCode >= 200 && response.statusCode < 300) {
      return data;
    } else {
      throw Exception(data['detail'] ?? 'Request failed with status: ${response.statusCode}');
    }
  }

  // ANALYTICS
  static Future<Map<String, dynamic>> getAnalyticsData({required String token}) async {
    try {
      final response = await http.get(
        Uri.parse('$baseUrl/api/v1/analytics'),
        headers: await getHeaders(token: token),
      );
      
      if (response.statusCode == 200) {
        return jsonDecode(response.body);
      } else {
        throw Exception('Failed to load analytics');
      }
    } catch (e) {
      throw Exception('Error fetching analytics: $e');
    }
  }

  static Future<int> getUserCount({required String token}) async {
    try {
      final response = await http.get(
        Uri.parse('$baseUrl/api/v1/users/count'),
        headers: await getHeaders(token: token),
      );
      
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        return data['count'] ?? 0;
      }
      return 0;
    } catch (e) {
      debugPrint('Error: $e');
      return 0;
    }
  }

  static Future<int> getPropertyCount({required String token}) async {
    try {
      final response = await http.get(
        Uri.parse('$baseUrl/api/v1/properties/count'),
        headers: await getHeaders(token: token),
      );
      
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        return data['count'] ?? 0;
      }
      return 0;
    } catch (e) {
      debugPrint('Error: $e');
      return 0;
    }
  }

  static Future<Map<String, int>> getPropertyCountsByStatus({required String token}) async {
    try {
      final response = await http.get(
        Uri.parse('$baseUrl/api/v1/properties/count-by-status'),
        headers: await getHeaders(token: token),
      );
      
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        return Map<String, int>.from(data);
      }
      return {'pending': 0, 'approved': 0, 'rejected': 0, 'sold': 0};
    } catch (e) {
      debugPrint('Error: $e');
      return {'pending': 0, 'approved': 0, 'rejected': 0, 'sold': 0};
    }
  }

  static Future<Map<String, int>> getPropertyCountsByType({required String token}) async {
    try {
      final response = await http.get(
        Uri.parse('$baseUrl/api/v1/properties/count-by-type'),
        headers: await getHeaders(token: token),
      );
      
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        return Map<String, int>.from(data);
      }
      return {};
    } catch (e) {
      debugPrint('Error: $e');
      return {};
    }
  }
}