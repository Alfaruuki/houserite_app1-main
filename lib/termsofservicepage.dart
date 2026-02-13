import 'package:flutter/material.dart';

class TermsOfServiceScreen extends StatelessWidget {
  const TermsOfServiceScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Terms of Service'),
        backgroundColor: Colors.blue[700],
        foregroundColor: Colors.white,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildSectionTitle('1. Acceptance of Terms'),
            _buildParagraph(
                'By accessing and using Houserite ("the Platform"), you agree to be bound by these Terms of Service and our Privacy Policy. If you disagree with any part, you may not access our services.'),

            _buildSectionTitle('2. Description of Service'),
            _buildParagraph(
                'Houserite is a digital marketplace connecting homeowners with renters and buyers in Nigeria. We provide verified property listings, search tools, and communication features to facilitate residential property transactions.'),

            _buildSectionTitle('3. User Accounts'),
            _buildParagraph(
                'You must create an account to access certain features. You are responsible for maintaining confidentiality and all activities under your account. Provide accurate information and update as necessary.'),

            _buildSectionTitle('4. Property Listings'),
            _buildParagraph(
                'Homeowners and agents warrant that all listings are accurate, current, and legally available. Houserite verifies listings but does not guarantee completeness. Fraudulent listings will be removed and may result in account termination.'),

            _buildSectionTitle('5. Transactions and Commissions'),
            _buildParagraph(
                'For completed transactions facilitated through Houserite:\n\n• Rentals: 50% of first month\'s rent\n• Sales: 1% of property sale price\nCommission is payable upon successful transaction completion.'),

            _buildSectionTitle('6. User Conduct'),
            _buildParagraph(
                'You agree not to:\n• Post false, misleading, or fraudulent information\n• Harass other users\n• Violate any laws\n• Attempt to circumvent our commission system\n• Damage the Platform\'s reputation'),

            _buildSectionTitle('7. Intellectual Property'),
            _buildParagraph(
                'All content on Houserite, including logos, text, and software, is our property. You may not reproduce, distribute, or create derivative works without permission.'),

            _buildSectionTitle('8. Limitation of Liability'),
            _buildParagraph(
                'Houserite acts as a platform connector and is not party to property transactions. We are not liable for:\n• User disputes\n• Property condition issues\n• Transaction failures\n• Financial losses'),

            _buildSectionTitle('9. Termination'),
            _buildParagraph(
                'We may suspend or terminate accounts that violate these terms. Users may terminate their account at any time through account settings.'),

            _buildSectionTitle('10. Changes to Terms'),
            _buildParagraph(
                'We reserve the right to modify these terms. Continued use after changes constitutes acceptance. Users will be notified of significant changes.'),

            _buildSectionTitle('11. Governing Law'),
            _buildParagraph(
                'These terms are governed by Nigerian law. Disputes shall be resolved in Nigerian courts.'),

            _buildSectionTitle('12. Contact Information'),
            _buildParagraph(
                'For questions about these Terms of Service, contact us at:\n\nEmail: info@houserite.com.ng\nPhone: +234 800 000 0000\nWebsite: www.houserite.com.ng'),

            const SizedBox(height: 20),
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.grey[100],
                borderRadius: BorderRadius.circular(8),
              ),
              child: const Text(
                'Last updated: November 2025',
                style: TextStyle(fontStyle: FontStyle.italic),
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