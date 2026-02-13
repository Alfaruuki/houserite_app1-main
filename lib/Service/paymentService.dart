/*import 'package:paystack_flutter_sdk/paystack_flutter_sdk.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';

class PaymentResponse {
  final bool success;
  final String message;
  final String reference;

  PaymentResponse({
    required this.success,
    required this.message,
    required this.reference,
  });
}

class PaymentService {
  static const String publicKey = 'pk_test_your_public_key_here'; // Use PUBLIC key
  final PaystackFlutterSdk _paystack = PaystackFlutterSdk();

  PaymentService() {
    _initializePaystack();
  }

  Future<void> _initializePaystack() async {
    try {
      // Corrected: PaystackFlutterSdk initialize method takes context as first parameter
      // If you don't have context here, you might need to initialize it differently
      // or pass context from the widget
      print("Paystack SDK ready - will initialize with context when needed");
    } catch (e) {
      print("Failed to initialize Paystack: $e");
    }
  }

  // Updated method to accept context for initialization
  Future<PaymentResponse> processPayment({
    required BuildContext context,
    required String email,
    required int amount,
    required String reference,
  }) async {
    try {
      // Step 1: Get access code from your server
      final String accessCode = await _getAccessCodeFromServer(
        email: email,
        amount: amount,
        reference: reference,
      );

      // Step 2: Initialize Paystack with context
      await _paystack.initialize(context, publicKey);

      // Step 3: Launch Paystack payment UI
      final response = await _paystack.launch(accessCode);

      return PaymentResponse(
        success: response.status == "success",
        message: response.message,
        reference: response.reference ?? reference,
      );
    } catch (e) {
      return PaymentResponse(
        success: false,
        message: e.toString(),
        reference: reference,
      );
    }
  }

  Future<String> _getAccessCodeFromServer({
    required String email,
    required int amount,
    required String reference,
  }) async {
    // Call your backend API to initialize transaction
    final response = await http.post(
      Uri.parse('https://your-backend.com/api/initialize-payment'),
      headers: {'Content-Type': 'application/json'},
      body: json.encode({
        'email': email,
        'amount': amount,
        'reference': reference,
      }),
    );

    if (response.statusCode == 200) {
      final data = json.decode(response.body);
      return data['access_code']; // Return the access code from your server
    } else {
      throw Exception('Failed to get access code from server');
    }
  }
}*/