import 'package:flutter/material.dart';
import 'package:houseriteapp/supabase_client.dart';

class CareersScreen2 extends StatelessWidget {
  const CareersScreen2({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Internship Programs at Houserite'),
        backgroundColor: Colors.blue[700],
        foregroundColor: Colors.white,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Hero Section for Internships
            _buildInternshipHeroSection(context),

            const SizedBox(height: 32),

            // Why Intern at Houserite Section
            _buildWhyInternSection(),

            const SizedBox(height: 32), // Fixed: removed duplicate

            // Internship Opportunities
            _buildInternshipSection(),

            const SizedBox(height: 32),

            // Application Process
            _buildApplicationProcessSection(),

            const SizedBox(height: 32),

            // Contact Section
            _buildContactSection(),

            const SizedBox(height: 20),
          ],
        ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () {
          _launchInternshipEmailApplication();
        },
        icon: const Icon(Icons.email),
        label: const Text('Apply for Internship'),
        backgroundColor: Colors.blue[700],
      ),
    );
  }

  // Hero Section for Internships
  Widget _buildInternshipHeroSection(BuildContext context) {
    return StreamBuilder<List<Map<String, dynamic>>>(
      stream: supabase
          .from('careers_content')
          .stream(primaryKey: ['id'])
          .eq('section', 'internship_hero')
          .map((list) => list.cast<Map<String, dynamic>>()),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return _buildInternshipHeroPlaceholder();
        }

        if (snapshot.hasError || !snapshot.hasData || snapshot.data!.isEmpty) {
          return _buildInternshipHeroPlaceholder();
        }

        final heroContent = snapshot.data!.first;

        return Container(
          width: double.infinity,
          padding: const EdgeInsets.all(24),
          decoration: BoxDecoration(
            color: Colors.blue[50],
            borderRadius: BorderRadius.circular(12),
          ),
          child: Column(
            children: [
              Text(
                heroContent['title'] ?? 'Launch Your Career with Houserite Internships',
                style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                  fontWeight: FontWeight.bold,
                  color: Colors.blue[800],
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 16),
              Text(
                heroContent['content'] ?? 'Gain real-world experience, work on meaningful projects, and kickstart your career in Nigeria\'s fastest-growing real estate tech company.',
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 16, height: 1.5),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildInternshipHeroPlaceholder() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: Colors.blue[50],
        borderRadius: BorderRadius.circular(12),
      ),
      child: const Column(
        children: [
          Text(
            'Launch Your Career with Houserite Internships',
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.bold,
              color: Colors.blue,
            ),
            textAlign: TextAlign.center,
          ),
          SizedBox(height: 16),
          Text(
            'Gain real-world experience, work on meaningful projects, and kickstart your career in Nigeria\'s fastest-growing real estate tech company.',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 16, height: 1.5),
          ),
        ],
      ),
    );
  }

  // Why Intern at Houserite Section
  Widget _buildWhyInternSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildSectionTitle('Why Intern at Houserite?'),
        _buildFeatureCard(
          icon: Icons.rocket_launch,
          title: 'Real Impact',
          description: 'Work on projects that directly impact how Nigerians find and rent homes',
        ),
        _buildFeatureCard(
          icon: Icons.work_history,
          title: 'Career Growth',
          description: 'Learn from experienced professionals and build your portfolio',
        ),
        _buildFeatureCard(
          icon: Icons.people,
          title: 'Mentorship',
          description: 'Get guidance from industry experts and company founders',
        ),
        _buildFeatureCard(
          icon: Icons.business_center,
          title: 'Future Opportunities',
          description: 'Top performers may receive full-time job offers after internship completion',
        ),
      ],
    );
  }

  // Internship Section
  Widget _buildInternshipSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildSectionTitle('Available Internship Programs'),

        // Dynamic Internships from database
        StreamBuilder<List<Map<String, dynamic>>>(
          stream: supabase
              .from('internship_programs')
              .stream(primaryKey: ['id'])
              .eq('is_active', true)
              .order('created_at', ascending: false)
              .map((list) => list.cast<Map<String, dynamic>>()),
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return const Center(child: CircularProgressIndicator());
            }

            if (snapshot.hasError) {
              debugPrint('Internships stream error: ${snapshot.error}');
              return _buildErrorState('Error loading internships: ${snapshot.error}');
            }

            if (!snapshot.hasData || snapshot.data!.isEmpty) {
              return _buildNoInternshipsState();
            }

            final internships = snapshot.data!;

            return Column(
              children: internships.map((internship) => _buildDynamicInternshipCard(internship)).toList(),
            );
          },
        ),
      ],
    );
  }

  Widget _buildDynamicInternshipCard(Map<String, dynamic> internship) {
    // Safely handle requirements
    List<String> requirements = [];
    if (internship['requirements'] != null) {
      if (internship['requirements'] is List) {
        requirements = (internship['requirements'] as List).map((req) => req.toString()).toList();
      }
    }

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      elevation: 2,
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              internship['title']?.toString() ?? 'Internship Title',
              style: const TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: Colors.blue,
              ),
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                Icon(Icons.schedule, size: 16, color: Colors.grey[600]),
                const SizedBox(width: 4),
                Text(
                    internship['duration']?.toString() ?? 'Duration not specified',
                    style: TextStyle(color: Colors.grey[600])
                ),
                const SizedBox(width: 16),
                Icon(Icons.location_on, size: 16, color: Colors.grey[600]),
                const SizedBox(width: 4),
                Text(
                    internship['location']?.toString() ?? 'Location not specified',
                    style: TextStyle(color: Colors.grey[600])
                ),
              ],
            ),
            if (internship['stipend'] != null) ...[
              const SizedBox(height: 4),
              Row(
                children: [
                  Icon(Icons.attach_money, size: 16, color: Colors.grey[600]),
                  const SizedBox(width: 4),
                  Text(
                    internship['stipend']!,
                    style: TextStyle(color: Colors.grey[600]),
                  ),
                ],
              ),
            ],
            const SizedBox(height: 12),
            Text(
                internship['description']?.toString() ?? 'No description available',
                style: const TextStyle(height: 1.5)
            ),

            // Show requirements if available
            if (requirements.isNotEmpty)
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const SizedBox(height: 12),
                  const Text(
                    'Requirements:',
                    style: TextStyle(fontWeight: FontWeight.bold),
                  ),
                  ...requirements.map((req) =>
                      Padding(
                        padding: const EdgeInsets.only(left: 8.0, top: 2),
                        child: Text('• $req', style: const TextStyle(fontSize: 14)),
                      )
                  ),
                ],
              ),

            const SizedBox(height: 16),
            Align(
              alignment: Alignment.centerRight,
              child: ElevatedButton(
                onPressed: () => _applyForInternship(internship['title']?.toString() ?? 'Unknown Internship'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.blue[700],
                  foregroundColor: Colors.white,
                ),
                child: const Text('Apply for this Internship'),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ADD THIS MISSING METHOD:
  Widget _buildErrorState(String message) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.red[50],
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        children: [
          Icon(Icons.error_outline, color: Colors.red[400]),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              message,
              style: TextStyle(color: Colors.red[700]),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildNoInternshipsState() {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: Colors.grey[50],
        borderRadius: BorderRadius.circular(8),
      ),
      child: Column(
        children: [
          Icon(Icons.work_outline, size: 48, color: Colors.grey[400]),
          const SizedBox(height: 16),
          const Text(
            'No internship openings at the moment',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: Colors.grey,
            ),
          ),
          const SizedBox(height: 8),
          const Text(
            'Check back later for internship opportunities',
            textAlign: TextAlign.center,
            style: TextStyle(color: Colors.grey),
          ),
        ],
      ),
    );
  }

  void _applyForInternship(String internshipTitle) {
    final Uri emailLaunchUri = Uri(
      scheme: 'mailto',
      path: 'houseriteservices@gmail.com',
      queryParameters: {
        'subject': 'Internship Application for $internshipTitle - Houserite',
      },
    );
    // You'll need to use url_launcher package for this
    // _launchUrl(emailLaunchUri.toString());
  }

  // Application Process Section
  Widget _buildApplicationProcessSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildSectionTitle('Internship Application Process'),
        _buildProcessStep('1. Application Review', 'Submit your CV and portfolio/previous work'),
        _buildProcessStep('2. Skills Assessment', 'Complete a practical task related to your field'),
        _buildProcessStep('3. Interview', '30-minute virtual chat with our team'),
        _buildProcessStep('4. Offer', 'Receive internship offer and onboarding details'),
        _buildProcessStep('5. Onboarding', 'Start your internship journey with Houserite!'),
      ],
    );
  }

  // Contact Section
  Widget _buildContactSection() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.grey[50],
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Ready to Start Your Internship Journey?',
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 8),
          const Text(
            'Send your CV and any relevant portfolio/work samples to:',
            style: TextStyle(fontSize: 16),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              const Icon(Icons.email, color: Colors.blue),
              const SizedBox(width: 8),
              GestureDetector(
                onTap: _launchInternshipEmailApplication,
                child: const Text(
                  'houseriteservices@gmail.com',
                  style: TextStyle(
                    color: Colors.blue,
                    fontSize: 16,
                    decoration: TextDecoration.underline,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          const Text(
            'Please specify "Internship Application" and your preferred field in the subject line.',
            style: TextStyle(fontStyle: FontStyle.italic),
          ),
          const SizedBox(height: 12),
          const Text(
            'Example: "Internship Application - Mobile App Development"',
            style: TextStyle(
              fontSize: 14,
              color: Colors.grey,
            ),
          ),
        ],
      ),
    );
  }

  // Helper Methods
  Widget _buildSectionTitle(String title) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16.0),
      child: Text(
        title,
        style: const TextStyle(
          fontSize: 22,
          fontWeight: FontWeight.bold,
          color: Colors.blue,
        ),
      ),
    );
  }

  Widget _buildFeatureCard({
    required IconData icon,
    required String title,
    required String description,
  }) {
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, color: Colors.blue, size: 24),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    description,
                    style: const TextStyle(height: 1.4),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildProcessStep(String step, String description) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12.0),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 32,
            height: 32,
            decoration: BoxDecoration(
              color: Colors.blue,
              borderRadius: BorderRadius.circular(16),
            ),
            child: Center(
              child: Text(
                step.substring(0, 1),
                style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  step,
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 16,
                  ),
                ),
                const SizedBox(height: 4),
                Text(description),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // Action Methods
  void _launchInternshipEmailApplication() {
    final Uri emailLaunchUri = Uri(
      scheme: 'mailto',
      path: 'houseriteservices@gmail.com',
      queryParameters: {
        'subject': 'Internship Application - Houserite',
      },
    );

    // You'll need to use url_launcher package for this
    // _launchUrl(emailLaunchUri.toString());
  }
}