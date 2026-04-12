import 'dart:convert';
import 'dart:typed_data';
import 'package:http/http.dart' as http;
import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import 'package:image_picker/image_picker.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

class ApiService {
  // Production Railway URL
  static const String baseUrl = 'https://houseriteapp-main-backend-production.up.railway.app';
  
  // Local development (uncomment to test locally)
  // static const String baseUrl = 'http://localhost:8000'; // For web and iOS simulator
  // static const String baseUrl = 'http://10.0.2.2:8000'; // For Android emulator
  
  static final _secureStorage = FlutterSecureStorage();
  
  static Future<String?> _getAccessToken() async {
    return await _secureStorage.read(key: 'auth_token');
  }
  
  static Future<void> _saveAccessToken(String token) async {
    await _secureStorage.write(key: 'auth_token', value: token);
  }

  static Future<String?> _getRefreshToken() async {
    return await _secureStorage.read(key: 'refresh_token');
  }

  static Future<void> _saveRefreshToken(String token) async {
    await _secureStorage.write(key: 'refresh_token', value: token);
  }

  /// Delete both auth_token and refresh_token from secure storage.
  static Future<void> deleteAllTokens() async {
    await _secureStorage.delete(key: 'auth_token');
    await _secureStorage.delete(key: 'refresh_token');
  }

  // ── JWT helpers ──────────────────────────────────────────────────────────

  /// Decode a JWT payload without verifying the signature (only for local expiry checks).
  static Map<String, dynamic>? _decodeJwtPayload(String token) {
    try {
      final parts = token.split('.');
      if (parts.length != 3) return null;
      // Base64Url-decode the payload section (pad if needed)
      String payload = parts[1].replaceAll('-', '+').replaceAll('_', '/');
      while (payload.length % 4 != 0) {
        payload += '=';
      }
      final decoded = utf8.decode(base64Decode(payload));
      return jsonDecode(decoded) as Map<String, dynamic>;
    } catch (_) {
      return null;
    }
  }

  /// Returns a valid access token, silently refreshing via the refresh token
  /// when the current access token has expired or expires within 60 seconds.
  static Future<String?> getValidToken() async {
    final token = await _getAccessToken();
    if (token == null) return null;

    try {
      final payload = _decodeJwtPayload(token);
      if (payload == null) return token;

      final exp = payload['exp'] as int?;
      if (exp == null) return token;

      final expiresAt = DateTime.fromMillisecondsSinceEpoch(exp * 1000, isUtc: true);
      final now = DateTime.now().toUtc();

      // Still fresh — return as-is
      if (expiresAt.isAfter(now.add(const Duration(seconds: 60)))) {
        return token;
      }

      // Expired or expiring soon — try refresh
      debugPrint('🔄 Access token expiring, refreshing…');
      final refreshToken = await _getRefreshToken();
      if (refreshToken == null) {
        debugPrint('⚠️ No refresh token stored');
        return null;
      }

      final result = await refreshTokens(refreshToken: refreshToken);
      final newAccess = result['access_token'] as String?;
      final newRefresh = result['refresh_token'] as String?;
      if (newAccess != null && newRefresh != null) {
        await _saveAccessToken(newAccess);
        await _saveRefreshToken(newRefresh);
        debugPrint('✅ Tokens refreshed silently');
        return newAccess;
      }
      return null;
    } catch (e) {
      debugPrint('❌ getValidToken error: $e');
      return token; // return original on unexpected errors
    }
  }
  
  static Future<Map<String, String>> getHeaders({String? token}) async {
    Map<String, String> headers = {
      'Content-Type': 'application/json',
    };
    
    if (token != null) {
      headers['Authorization'] = 'Bearer $token';
    }
    
    return headers;
  }
  
  // SIGNUP - Enhanced with security measures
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
      // Input validation
      if (email.isEmpty || password.isEmpty || firstName.isEmpty || lastName.isEmpty) {
        throw Exception('All required fields must be filled');
      }
      
      if (!_isValidEmail(email)) {
        throw Exception('Invalid email format');
      }
      
      if (password.length < 6) {
        throw Exception('Password must be at least 6 characters');
      }
      
      if (password.length > 128) {
        throw Exception('Password is too long');
      }
      
      // Build body excluding null values
      Map<String, dynamic> bodyData = {
        'email': email.toLowerCase().trim(),
        'password': password,
        'first_name': firstName.trim(),
        'last_name': lastName.trim(),
        'user_type': userType,
      };
      
      // Only add optional fields if they have values
      if (address != null && address.isNotEmpty) bodyData['address'] = address.trim();
      if (city != null && city.isNotEmpty) bodyData['city'] = city.trim();
      if (state != null && state.isNotEmpty) bodyData['state'] = state.trim();
      if (phoneNumber != null && phoneNumber.isNotEmpty) bodyData['phone_number'] = phoneNumber.trim();
      if (dateOfBirth != null && dateOfBirth.isNotEmpty) bodyData['date_of_birth'] = dateOfBirth.trim();
      
      final response = await http.post(
        Uri.parse('$baseUrl/api/v1/auth/signup'),
        headers: await getHeaders(),
        body: jsonEncode(bodyData),
      ).timeout(
        const Duration(seconds: 20),
        onTimeout: () => throw Exception('Signup request timed out'),
      );
      
      return _handleResponse(response);
    } catch (e) {
      debugPrint('❌ Signup error: $e');
      throw Exception(_getSecureErrorMessage(e.toString()));
    }
  }
  
  // LOGIN - Enhanced with security measures
  static Future<Map<String, dynamic>> login({
    required String email,
    required String password,
  }) async {
    try {
      // Input validation
      if (email.isEmpty || password.isEmpty) {
        throw Exception('Email and password are required');
      }
      
      if (!_isValidEmail(email)) {
        throw Exception('Invalid email format');
      }
      
      if (password.length < 6) {
        throw Exception('Password must be at least 6 characters');
      }
      
      // Secure login request with timeout
      final response = await http.post(
        Uri.parse('$baseUrl/api/v1/auth/login'),
        headers: {
          'Content-Type': 'application/x-www-form-urlencoded',
        },
        body: 'username=${Uri.encodeComponent(email)}&password=${Uri.encodeComponent(password)}',
      ).timeout(
        const Duration(seconds: 15),
        onTimeout: () => throw Exception('Login request timed out. Please check your connection.'),
      );
      
      final result = _handleResponse(response);
      
      // Validate token presence in response
      if (result['access_token'] == null || result['access_token'].toString().isEmpty) {
        throw Exception('Invalid authentication response');
      }
      
      // Save tokens securely
      await _saveAccessToken(result['access_token']);
      if (result['refresh_token'] != null) {
        await _saveRefreshToken(result['refresh_token']);
      }
      
      return result;
    } catch (e) {
      debugPrint('❌ Login error: $e');
      throw Exception(_getSecureErrorMessage(e.toString()));
    }
  }
  
  // Helper: Email validation
  static bool _isValidEmail(String email) {
    final regex = RegExp(r'^[a-zA-Z0-9._%+-]+@[a-zA-Z0-9.-]+\.[a-zA-Z]{2,}$');
    return regex.hasMatch(email);
  }
  
  // Helper: Get secure error message (don't expose sensitive details)
  static String _getSecureErrorMessage(String error) {
    if (error.contains('timed out')) {
      return 'Request timed out. Please check your internet connection.';
    }
    if (error.contains('Connection refused')) {
      return 'Unable to reach the server. Please try again later.';
    }
    if (error.contains('Invalid authentication')) {
      return 'Invalid email or password';
    }
    if (error.contains('Password must be')) {
      return error;
    }
    if (error.contains('Invalid email')) {
      return error;
    }
    if (error.contains('Email and password')) {
      return error;
    }
    // Generic message for unknown errors
    return 'An error occurred. Please try again.';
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
  
  // REFRESH TOKENS — exchange a valid refresh token for a new access + refresh pair
  static Future<Map<String, dynamic>> refreshTokens({
    required String refreshToken,
  }) async {
    try {
      final response = await http.post(
        Uri.parse('$baseUrl/api/v1/auth/refresh'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({'refresh_token': refreshToken}),
      ).timeout(
        const Duration(seconds: 15),
        onTimeout: () => throw Exception('Token refresh request timed out'),
      );
      return _handleResponse(response);
    } catch (e) {
      debugPrint('❌ refreshTokens error: $e');
      throw Exception('Token refresh failed: $e');
    }
  }

  /// Revoke the stored refresh token server-side and clear both tokens locally.
  static Future<void> logout() async {
    try {
      final refreshToken = await _getRefreshToken();
      if (refreshToken != null) {
        await http.post(
          Uri.parse('$baseUrl/api/v1/auth/logout'),
          headers: {'Content-Type': 'application/json'},
          body: jsonEncode({'refresh_token': refreshToken}),
        ).timeout(const Duration(seconds: 10));
      }
    } catch (e) {
      debugPrint('⚠️ Logout API call failed (non-critical): $e');
    } finally {
      await deleteAllTokens();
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
            data.map((item) => item is Map ? _normalizeImageUrls(Map<String, dynamic>.from(item)) : {})
          );
        } else if (data is Map) {
          return [_normalizeImageUrls(Map<String, dynamic>.from(data))];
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
  
  // Helper function to normalize image URLs from http to https
  static Map<String, dynamic> _normalizeImageUrls(Map<String, dynamic> property) {
    if (property.containsKey('image_urls') && property['image_urls'] is List) {
      final imageUrls = (property['image_urls'] as List).cast<String>();
      property['image_urls'] = imageUrls.map((url) {
        // Remove ALL whitespace including embedded newlines and tabs
        url = url.replaceAll(RegExp(r'\s+'), '');
        // Convert http to https if it's a houseapp image URL
        if (url.startsWith('http://houseapp-')) {
          return url.replaceFirst('http://', 'https://');
        }
        return url;
      }).toList();
    }
    return property;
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
    XFile? videoFile,  // Accept XFile instead of videoUrl path
    double? houseriteCharges,
    double? serviceChargePercentage,
    required String token,
  }) async {
    try {
      // If video file is provided, upload it first
      String? uploadedVideoUrl;
      if (videoFile != null) {
        debugPrint('🎬 Video file provided: ${videoFile.name}');
        uploadedVideoUrl = await _uploadVideoBytes(videoFile, token);
        debugPrint('⬆️ Uploaded video URL: $uploadedVideoUrl');
      } else {
        debugPrint('⏭️ No video file provided');
      }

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
      if (uploadedVideoUrl != null) {
        bodyData['video_url'] = uploadedVideoUrl;
        debugPrint('📹 Video URL added to property data: $uploadedVideoUrl');
      }
      if (houseriteCharges != null) bodyData['houserite_charges'] = houseriteCharges;
      if (serviceChargePercentage != null) bodyData['service_charge_percentage'] = serviceChargePercentage;
      
      debugPrint('📤 Sending property data to API');
      
      final response = await http.post(
        Uri.parse('$baseUrl/api/v1/properties'),
        headers: await getHeaders(token: token),
        body: jsonEncode(bodyData),
      );
      
      debugPrint('📥 Property creation response: ${response.statusCode}');
      debugPrint('📄 Response body: ${response.body}');
      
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

  // REGISTER FCM TOKEN
  static Future<Map<String, dynamic>> registerFcmToken({
    required String fcmToken,
    String? token,
  }) async {
    try {
      final authToken = token ?? await getValidToken();
      if (authToken == null || authToken.isEmpty) {
        throw Exception('No valid authentication token found');
      }

      final response = await http.post(
        Uri.parse('$baseUrl/api/v1/notifications/register-token'),
        headers: await getHeaders(token: authToken),
        body: jsonEncode({'fcm_token': fcmToken}),
      );

      return _handleResponse(response);
    } catch (e) {
      throw Exception('Failed to register FCM token: $e');
    }
  }

  // GET NOTIFICATION PREFERENCES
  static Future<Map<String, dynamic>> getNotificationPreferences({
    String? token,
  }) async {
    try {
      final authToken = token ?? await getValidToken();
      if (authToken == null || authToken.isEmpty) {
        throw Exception('No valid authentication token found');
      }

      final response = await http.get(
        Uri.parse('$baseUrl/api/v1/notifications/preferences'),
        headers: await getHeaders(token: authToken),
      );

      return _handleResponse(response);
    } catch (e) {
      throw Exception('Failed to fetch notification preferences: $e');
    }
  }

  // UPDATE NOTIFICATION PREFERENCES
  static Future<Map<String, dynamic>> updateNotificationPreferences({
    required bool notificationsEnabled,
    required bool propertyAlertsEnabled,
    required bool messageAlertsEnabled,
    required bool newsletterEnabled,
    String? token,
  }) async {
    try {
      final authToken = token ?? await getValidToken();
      if (authToken == null || authToken.isEmpty) {
        throw Exception('No valid authentication token found');
      }

      final response = await http.put(
        Uri.parse('$baseUrl/api/v1/notifications/preferences'),
        headers: await getHeaders(token: authToken),
        body: jsonEncode({
          'notifications_enabled': notificationsEnabled,
          'property_alerts_enabled': propertyAlertsEnabled,
          'message_alerts_enabled': messageAlertsEnabled,
          'newsletter_enabled': newsletterEnabled,
        }),
      );

      return _handleResponse(response);
    } catch (e) {
      throw Exception('Failed to update notification preferences: $e');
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

  // GET BANK DETAILS
  static Future<Map<String, dynamic>> getBankDetails({
    String? token,
  }) async {
    try {
      // Build headers - token is optional
      Map<String, String> headers = {
        'Content-Type': 'application/json',
      };
      
      if (token != null && token.isNotEmpty) {
        headers['Authorization'] = 'Bearer $token';
      }
      
      final response = await http.get(
        Uri.parse('$baseUrl/admin/bank-details'),
        headers: headers,
      ).timeout(const Duration(seconds: 10));

      if (response.statusCode == 200) {
        return jsonDecode(response.body) as Map<String, dynamic>;
      } else if (response.statusCode == 404) {
        // Return default bank details if endpoint doesn't exist yet
        return {
          'bank_name': 'Jaiz Bank',
          'account_number': '1234 5678 9012 3456',
          'account_name': 'Houserite Ltd',
        };
      } else {
        throw Exception('Failed to fetch bank details: ${response.statusCode}');
      }
    } catch (e) {
      // Return default bank details on error
      debugPrint('Error fetching bank details: $e');
      return {
        'bank_name': 'Jaiz Bank',
        'account_number': '1234 5678 9012 3456',
        'account_name': 'Houserite Ltd',
      };
    }
  }

  // SAVE BANK DETAILS
  static Future<void> saveBankDetails({
    required Map<String, dynamic> bankDetails,
    required String token,
  }) async {
    try {
      final response = await http.post(
        Uri.parse('$baseUrl/admin/bank-details'),
        headers: {
          'Authorization': 'Bearer $token',
          'Content-Type': 'application/json',
        },
        body: jsonEncode(bankDetails),
      ).timeout(const Duration(seconds: 10));

      if (response.statusCode == 200 || response.statusCode == 201) {
        debugPrint('✅ Bank details saved successfully');
      } else {
        throw Exception(
          'Failed to save bank details: ${response.statusCode} - ${response.body}',
        );
      }
    } catch (e) {
      throw Exception('Error saving bank details: $e');
    }
  }

  // GET CONTENT (Generic for any content type)
  static Future<Map<String, dynamic>> getContent({
    required String contentType,
    String? token,
  }) async {
    try {
      Map<String, String> headers = {
        'Content-Type': 'application/json',
      };
      
      if (token != null && token.isNotEmpty) {
        headers['Authorization'] = 'Bearer $token';
      }

      final response = await http.get(
        Uri.parse('$baseUrl/admin/content/$contentType'),
        headers: headers,
      ).timeout(const Duration(seconds: 10));

      if (response.statusCode == 200) {
        return jsonDecode(response.body) as Map<String, dynamic>;
      } else if (response.statusCode == 404) {
        // Return empty content if not found
        return {'content': ''};
      } else {
        throw Exception('Failed to fetch content: ${response.statusCode}');
      }
    } catch (e) {
      debugPrint('Error fetching content: $e');
      return {'content': ''};
    }
  }

  // SAVE CONTENT (Generic for any content type)
  static Future<void> saveContent({
    required String contentType,
    required Map<String, dynamic> data,
    required String token,
  }) async {
    try {
      final response = await http.post(
        Uri.parse('$baseUrl/admin/content/$contentType'),
        headers: {
          'Authorization': 'Bearer $token',
          'Content-Type': 'application/json',
        },
        body: jsonEncode(data),
      ).timeout(const Duration(seconds: 10));

      if (response.statusCode == 200 || response.statusCode == 201) {
        debugPrint('✅ Content saved successfully: $contentType');
      } else {
        throw Exception(
          'Failed to save content: ${response.statusCode} - ${response.body}',
        );
      }
    } catch (e) {
      throw Exception('Error saving content: $e');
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
      // Normalize image URLs if this is a property response
      if (data is Map<String, dynamic>) {
        return _normalizeImageUrls(data);
      }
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

  // UPLOAD IMAGE AS BASE64 (for property images)
  static Future<String> uploadImageAsBase64({
    required Uint8List imageBytes,
    required String fileName,
    String? token,
  }) async {
    try {
      // Convert image bytes to base64 data URL
      final base64Image = base64Encode(imageBytes);
      final dataUrl = 'data:image/jpeg;base64,$base64Image';
      
      debugPrint('📸 Image prepared as base64: ${fileName}, Size: ${base64Image.length} characters');
      
      return dataUrl;
    } catch (e) {
      throw Exception('Image processing error: $e');
    }
  }

  // UPLOAD VIDEO (for 3D tour) - Works on web, Android, iOS
  static Future<String?> _uploadVideoBytes(XFile videoFile, String token) async {
    try {
      debugPrint('🎬 Starting video upload: ${videoFile.name}');
      
      // Read video bytes (works on all platforms: web, Android, iOS)
      final bytes = await videoFile.readAsBytes();
      final sizeMB = bytes.length / (1024 * 1024);
      debugPrint('🎥 Video size: ${sizeMB.toStringAsFixed(2)} MB');

      // Create multipart request
      var request = http.MultipartRequest(
        'POST',
        Uri.parse('$baseUrl/api/v1/videos/upload'),
      );
      debugPrint('📮 Posting to: $baseUrl/api/v1/videos/upload');

      // Add video file using bytes (works on all platforms)
      request.files.add(
        http.MultipartFile.fromBytes(
          'file',  // Match backend field name 'file' not 'video'
          bytes,
          filename: videoFile.name,
        ),
      );

      // Add headers
      final headers = await getHeaders(token: token);
      request.headers.addAll(headers);

      // Send request
      final streamedResponse = await request.send();
      final response = await http.Response.fromStream(streamedResponse);

      debugPrint('📥 Video upload response: ${response.statusCode}');
      debugPrint('📄 Response body: ${response.body}');

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        final videoUrl = data['url'] as String?;
        debugPrint('✅ Video uploaded successfully: $videoUrl');
        return videoUrl;
      } else {
        debugPrint('❌ Video upload failed: ${response.statusCode} - ${response.body}');
        return null;
      }
    } catch (e) {
      debugPrint('❌ Video upload error: $e');
      return null;
    }
  }
}