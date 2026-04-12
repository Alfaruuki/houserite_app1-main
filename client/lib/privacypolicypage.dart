import 'package:flutter/material.dart';
import 'package:houseriteapp/Service/api_service.dart';

class PrivacyPolicyScreen extends StatefulWidget {
  const PrivacyPolicyScreen({super.key});

  @override
  State<PrivacyPolicyScreen> createState() => _PrivacyPolicyScreenState();
}

class _PrivacyPolicyScreenState extends State<PrivacyPolicyScreen> {
  String? _privacyContent;
  bool _isLoading = true;
  static const String _contactPhone = '+234 814 512 0263';

  String _normalizeContactPhone(String content) {
    final phonePattern = RegExp(r'(\+?234[\s-]?\d{3}[\s-]?\d{3}[\s-]?\d{4}|0\d{10})');
    return content.replaceAll(phonePattern, _contactPhone);
  }

  @override
  void initState() {
    super.initState();
    _loadPrivacyContent();
  }

  Future<void> _loadPrivacyContent() async {
    try {
      final content = await ApiService.getContent(
        contentType: 'privacy_policy',
      );
      final rawContent = content['content'] ?? _getDefaultPrivacy();
      
      setState(() {
        _privacyContent = _normalizeContactPhone(rawContent);
        _isLoading = false;
      });
    } catch (e) {
      debugPrint('Error loading privacy policy: $e');
      setState(() {
        _privacyContent = _normalizeContactPhone(_getDefaultPrivacy());
        _isLoading = false;
      });
    }
  }

  String _getDefaultPrivacy() {
    return '''1. Information We Collect

Personal Information:
• Name, email, phone number
• Location data
• Property preferences
• Payment information for transactions
• Communication history

Automatically Collected:
• Device information
• IP address
• Usage patterns and search history
• Cookies and similar technologies

2. How We Use Your Information

• Provide and improve our services
• Verify user identities and listings
• Facilitate property transactions
• Send relevant property matches
• Process payments and commissions
• Communicate platform updates
• Ensure platform security

3. Information Sharing

We may share information with:
• Other users (limited contact info for transaction purposes)
• Service providers (payment processors, hosting)
• Legal authorities when required by law
• Business partners with user consent

We do not sell personal information to third parties.

4. Data Security

We implement security measures including:
• Encryption of sensitive data
• Secure servers
• Access controls
• Regular security assessments

5. User Rights

You have the right to:
• Access your personal data
• Correct inaccurate information
• Delete your account and data
• Opt-out of marketing communications
• Export your data

6. Cookies and Tracking

We use cookies to:
• Remember user preferences
• Analyze platform usage
• Improve user experience
• Deliver targeted advertisements

7. Third-Party Services

Our platform may integrate with:
• Payment processors
• Map services
• Social media platforms
• Analytics providers

8. Data Retention

We retain personal data for as long as necessary to provide services and comply with legal obligations. Inactive accounts may be deleted after 24 months.

9. Children's Privacy

Houserite is not intended for users under 18. We do not knowingly collect data from children.

10. International Transfers

Data is primarily processed in Nigeria. By using our services, you consent to this processing.

11. Changes to Privacy Policy

We may update this policy. Continued use after changes constitutes acceptance. Significant changes will be notified.

12. Contact Us

For privacy concerns or data requests:
Email: houseriteservices@gmail.com
Phone: +234 814 512 0263''';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Privacy Policy'),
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
                    _privacyContent ?? 'Privacy policy not available',
                    style: const TextStyle(fontSize: 14, height: 1.6),
                  ),
                  const SizedBox(height: 20),
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: Colors.grey[100],
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: const Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Consent',
                          style: TextStyle(fontWeight: FontWeight.bold),
                        ),
                        SizedBox(height: 8),
                        Text(
                          'By using Houserite, you consent to our Privacy Policy and Terms of Service.',
                          style: TextStyle(fontStyle: FontStyle.italic),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
    );
  }
}