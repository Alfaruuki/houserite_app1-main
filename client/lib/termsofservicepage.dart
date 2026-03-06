import 'package:flutter/material.dart';
import 'package:houseriteapp/Service/api_service.dart';

class TermsOfServiceScreen extends StatefulWidget {
  const TermsOfServiceScreen({super.key});

  @override
  State<TermsOfServiceScreen> createState() => _TermsOfServiceScreenState();
}

class _TermsOfServiceScreenState extends State<TermsOfServiceScreen> {
  String? _termsContent;
  bool _isLoading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _loadTermsContent();
  }

  Future<void> _loadTermsContent() async {
    try {
      final content = await ApiService.getContent(
        contentType: 'terms_and_conditions',
      );
      
      setState(() {
        _termsContent = content['content'] ?? _getDefaultTerms();
        _isLoading = false;
      });
    } catch (e) {
      debugPrint('Error loading terms: $e');
      setState(() {
        _termsContent = _getDefaultTerms();
        _isLoading = false;
      });
    }
  }

  String _getDefaultTerms() {
    return '''1. Acceptance of Terms
By accessing and using Houserite ("the Platform"), you agree to be bound by these Terms of Service and our Privacy Policy. If you disagree with any part, you may not access our services.

2. Description of Service
Houserite is a digital marketplace connecting homeowners with renters and buyers in Nigeria. We provide verified property listings, search tools, and communication features to facilitate residential property transactions.

3. User Accounts
You must create an account to access certain features. You are responsible for maintaining confidentiality and all activities under your account. Provide accurate information and update as necessary.

4. Property Listings
Homeowners and agents warrant that all listings are accurate, current, and legally available. Houserite verifies listings but does not guarantee completeness. Fraudulent listings will be removed and may result in account termination.

5. Transactions and Commissions
For completed transactions facilitated through Houserite:
• Rentals: 50% of first month's rent
• Sales: 1% of property sale price
Commission is payable upon successful transaction completion.

6. User Conduct
You agree not to:
• Post false, misleading, or fraudulent information
• Harass other users
• Violate any laws
• Attempt to circumvent our commission system
• Damage the Platform's reputation

7. Intellectual Property
All content on Houserite, including logos, text, and software, is our property. You may not reproduce, distribute, or create derivative works without permission.

8. Limitation of Liability
Houserite acts as a platform connector and is not party to property transactions. We are not liable for:
• User disputes
• Property condition issues
• Transaction failures
• Financial losses

9. Termination
We may suspend or terminate accounts that violate these terms. Users may terminate their account at any time through account settings.

10. Changes to Terms
We reserve the right to modify these terms. Continued use after changes constitutes acceptance. Users will be notified of significant changes.

11. Governing Law
These terms are governed by Nigerian law. Disputes shall be resolved in Nigerian courts.

12. Contact Information
For questions about these Terms of Service, contact us at:
Email: info@houserite.com.ng
Phone: +234 800 000 0000
Website: www.houserite.com.ng''';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Terms of Service'),
        backgroundColor: Colors.blue[700],
        foregroundColor: Colors.white,
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : SingleChildScrollView(
              padding: const EdgeInsets.all(16.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    _termsContent ?? 'Terms not available',
                    style: const TextStyle(fontSize: 14, height: 1.6),
                  ),
                  const SizedBox(height: 20),
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: Colors.grey[100],
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: const Text(
                      'Last updated: February 2026',
                      style: TextStyle(fontStyle: FontStyle.italic),
                    ),
                  ),
                ],
              ),
            ),
    );
  }
}