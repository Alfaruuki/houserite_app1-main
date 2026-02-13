import 'package:flutter/material.dart';

class PrivacyPolicyScreen extends StatelessWidget {
  const PrivacyPolicyScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Privacy Policy'),
        backgroundColor: Colors.blue[700],
        foregroundColor: Colors.white,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildSectionTitle('1. Information We Collect'),
            _buildSubtitle('Personal Information:'),
            _buildParagraph(
                '• Name, email, phone number\n• Location data\n• Property preferences\n• Payment information for transactions\n• Communication history'),

            _buildSubtitle('Automatically Collected:'),
            _buildParagraph(
                '• Device information\n• IP address\n• Usage patterns and search history\n• Cookies and similar technologies'),

            _buildSectionTitle('2. How We Use Your Information'),
            _buildParagraph(
                '• Provide and improve our services\n• Verify user identities and listings\n• Facilitate property transactions\n• Send relevant property matches\n• Process payments and commissions\n• Communicate platform updates\n• Ensure platform security'),

            _buildSectionTitle('3. Information Sharing'),
            _buildParagraph(
                'We may share information with:\n\n• Other users (limited contact info for transaction purposes)\n• Service providers (payment processors, hosting)\n• Legal authorities when required by law\n• Business partners with user consent'),

            _buildParagraph(
                'We do not sell personal information to third parties.'),

            _buildSectionTitle('4. Data Security'),
            _buildParagraph(
                'We implement security measures including:\n• Encryption of sensitive data\n• Secure servers\n• Access controls\n• Regular security assessments'),

            _buildSectionTitle('5. User Rights'),
            _buildParagraph(
                'You have the right to:\n• Access your personal data\n• Correct inaccurate information\n• Delete your account and data\n• Opt-out of marketing communications\n• Export your data'),

            _buildSectionTitle('6. Cookies and Tracking'),
            _buildParagraph(
                'We use cookies to:\n• Remember user preferences\n• Analyze platform usage\n• Improve user experience\n• Deliver targeted advertisements'),

            _buildSectionTitle('7. Third-Party Services'),
            _buildParagraph(
                'Our platform may integrate with:\n• Payment processors\n• Map services\n• Social media platforms\n• Analytics providers'),

            _buildSectionTitle('8. Data Retention'),
            _buildParagraph(
                'We retain personal data for as long as necessary to provide services and comply with legal obligations. Inactive accounts may be deleted after 24 months.'),

            _buildSectionTitle('9. Children\'s Privacy'),
            _buildParagraph(
                'Houserite is not intended for users under 18. We do not knowingly collect data from children.'),

            _buildSectionTitle('10. International Transfers'),
            _buildParagraph(
                'Data is primarily processed in Nigeria. By using our services, you consent to this processing.'),

            _buildSectionTitle('11. Changes to Privacy Policy'),
            _buildParagraph(
                'We may update this policy. Continued use after changes constitutes acceptance. Significant changes will be notified.'),

            _buildSectionTitle('12. Contact Us'),
            _buildParagraph(
                'For privacy concerns or data requests:\n\nEmail: info@houserite.com.ng\nPhone: +234 800 000 0000\nAddress: [Your Business Address]'),

            _buildSectionTitle('13. Data Protection Officer'),
            _buildParagraph(
                'Contact our Data Protection Officer at: dpo@houserite.com.ng'),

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

  Widget _buildSectionTitle(String title) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8.0),
      child: Text(
        title,
        style: const TextStyle(
          fontSize: 18,
          fontWeight: FontWeight.bold,
          color: Colors.blue,
        ),
      ),
    );
  }

  Widget _buildSubtitle(String subtitle) {
    return Padding(
      padding: const EdgeInsets.only(top: 8.0, bottom: 4.0),
      child: Text(
        subtitle,
        style: const TextStyle(
          fontSize: 16,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }

  Widget _buildParagraph(String text) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16.0),
      child: Text(
        text,
        style: const TextStyle(fontSize: 14, height: 1.5),
      ),
    );
  }
}