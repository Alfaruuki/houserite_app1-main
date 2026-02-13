import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:houseriteapp/ThemeProvider.dart';

class AboutPage extends StatelessWidget {
  const AboutPage({super.key});

  @override
  Widget build(BuildContext context) {
    final themeProvider = Provider.of<ThemeProvider>(context);
    final theme = Theme.of(context);
    final isDarkMode = themeProvider.isDarkMode;

    return Scaffold(
      appBar: AppBar(
        title: const Text('About Houserite'),
        centerTitle: true,
        backgroundColor: theme.appBarTheme.backgroundColor,
        foregroundColor: theme.appBarTheme.foregroundColor,
      ),
      backgroundColor: theme.colorScheme.surface,
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildHeaderSection(theme, isDarkMode),
            const SizedBox(height: 20),
            _buildMissionSection(theme, isDarkMode),
            const SizedBox(height: 20),
            _buildProblemSolutionSection(theme, isDarkMode),
            const SizedBox(height: 20),
            _buildFeaturesSection(theme, isDarkMode),
            const SizedBox(height: 20),
            _buildContactSection(theme, isDarkMode),
          ],
        ),
      ),
    );
  }

  Widget _buildHeaderSection(ThemeData theme, bool isDarkMode) {
    return Column(
      children: [
        Image.asset('assets/logo.jpg', height: 100),
        const SizedBox(height: 10),
        Text(
          'Revolutionizing Residential Real Estate in Nigeria',
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.bold,
            color: theme.colorScheme.primary,
          ),
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: 10),
        Text(
          'Houserite is a digital platform bridging the gap between homeowners and renters/buyers in Nigerian cities. '
              'We simplify property search through verified listings and intuitive technology.',
          textAlign: TextAlign.center,
          style: TextStyle(
            color: theme.colorScheme.onSurface,
          ),
        ),
      ],
    );
  }

  Widget _buildMissionSection(ThemeData theme, bool isDarkMode) {
    return Card(
      elevation: 3,
      color: theme.cardColor,
      child: Padding(
        padding: const EdgeInsets.all(15),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Our Vision & Mission',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: theme.colorScheme.onSurface,
              ),
            ),
            const SizedBox(height: 10),
            Text(
              'Vision:',
              style: TextStyle(
                fontWeight: FontWeight.bold,
                color: theme.colorScheme.onSurface,
              ),
            ),
            Text(
              'To be Nigeria\'s most trusted digital marketplace for residential property rentals and sales.',
              style: TextStyle(color: theme.colorScheme.onSurface),
            ),
            const SizedBox(height: 10),
            Text(
              'Mission:',
              style: TextStyle(
                fontWeight: FontWeight.bold,
                color: theme.colorScheme.onSurface,
              ),
            ),
            Text(
              'To simplify, secure, and scale property transactions through technology.',
              style: TextStyle(color: theme.colorScheme.onSurface),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildProblemSolutionSection(ThemeData theme, bool isDarkMode) {
    return Card(
      elevation: 3,
      color: theme.cardColor,
      child: Padding(
        padding: const EdgeInsets.all(15),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'The Problem We Solve',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: theme.colorScheme.onSurface,
              ),
            ),
            const SizedBox(height: 10),
            Text(
              '• Fraudulent listings and scams',
              style: TextStyle(color: theme.colorScheme.onSurface),
            ),
            Text(
              '• Lack of transparency in property data',
              style: TextStyle(color: theme.colorScheme.onSurface),
            ),
            Text(
              '• High reliance on unreliable agents',
              style: TextStyle(color: theme.colorScheme.onSurface),
            ),
            Text(
              '• Stressful property search experiences',
              style: TextStyle(color: theme.colorScheme.onSurface),
            ),
            const SizedBox(height: 15),
            Text(
              'Our Solution',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: theme.colorScheme.onSurface,
              ),
            ),
            const SizedBox(height: 10),
            Text(
              '• Verified, agent-free property platform',
              style: TextStyle(color: theme.colorScheme.onSurface),
            ),
            Text(
              '• AI-powered search and matching',
              style: TextStyle(color: theme.colorScheme.onSurface),
            ),
            Text(
              '• Secure communication and transaction tools',
              style: TextStyle(color: theme.colorScheme.onSurface),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildFeaturesSection(ThemeData theme, bool isDarkMode) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Key Features',
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.bold,
            color: theme.colorScheme.onSurface,
          ),
        ),
        const SizedBox(height: 10),
        Wrap(
          spacing: 10,
          runSpacing: 10,
          children: [
            _buildFeatureChip('Verified Listings', theme),
            _buildFeatureChip('AI Matchmaking', theme),
            _buildFeatureChip('3D Tours', theme),
            _buildFeatureChip('Neighborhood Insights', theme),
            _buildFeatureChip('Instant Booking', theme),
            _buildFeatureChip('Digital Documentation', theme),
          ],
        ),
      ],
    );
  }

  Widget _buildFeatureChip(String text, ThemeData theme) {
    return Chip(
      label: Text(
        text,
        style: TextStyle(color: theme.colorScheme.onSurface),
      ),
      backgroundColor: theme.colorScheme.primary.withOpacity(0.1),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(8),
      ),
    );
  }

  Widget _buildContactSection(ThemeData theme, bool isDarkMode) {
    return Card(
      elevation: 3,
      color: theme.cardColor,
      child: Padding(
        padding: const EdgeInsets.all(15),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Contact Us',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: theme.colorScheme.onSurface,
              ),
            ),
            const SizedBox(height: 10),
            _buildContactItem(Icons.email, 'houseriteservices@gmail.com', theme),
            _buildContactItem(Icons.phone, '+234 800 000 0000', theme),
            _buildContactItem(Icons.web, 'www.houserite.ng', theme),
          ],
        ),
      ),
    );
  }

  Widget _buildContactItem(IconData icon, String text, ThemeData theme) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        children: [
          Icon(icon, size: 20, color: theme.colorScheme.primary),
          const SizedBox(width: 10),
          Text(
            text,
            style: TextStyle(color: theme.colorScheme.onSurface),
          ),
        ],
      ),
    );
  }
}