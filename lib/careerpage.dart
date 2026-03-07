import 'package:flutter/material.dart';
import 'package:houseriteapp/supabase_client.dart';

class CareersScreen extends StatelessWidget {
  const CareersScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Career at Houserite'),
        backgroundColor: Colors.blue[700],
        foregroundColor: Colors.white,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Hero Section
            _buildHeroSection(context),

            const SizedBox(height: 32),

            // Why Join Houserite Section
            _buildWhyJoinSection(),

            const SizedBox(height: 32),

            // Current Openings
            _buildCurrentOpeningsSection(),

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
          _launchEmailApplication();
        },
        icon: const Icon(Icons.email),
        label: const Text('Apply Now'),
        backgroundColor: Colors.blue[700],
      ),
    );
  }

  // Hero Section
  Widget _buildHeroSection(BuildContext context) {
    return StreamBuilder<List<Map<String, dynamic>>>(
      stream: supabase
          .from('careers_content')
          .stream(primaryKey: ['id'])
          .eq('section', 'hero')
          .map((list) => list.cast<Map<String, dynamic>>()),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return _buildHeroPlaceholder();
        }

        if (snapshot.hasError || !snapshot.hasData || snapshot.data!.isEmpty) {
          return _buildHeroPlaceholder();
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
                heroContent['title'] ?? 'Join the Revolution in Nigerian Real Estate',
                style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                  fontWeight: FontWeight.bold,
                  color: Colors.blue[800],
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 16),
              Text(
                heroContent['content'] ?? 'We\'re building Nigeria\'s most trusted digital marketplace for residential property. Join us in making house hunting safe, fast, and reliable for millions of Nigerians.',
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 16, height: 1.5),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildHeroPlaceholder() {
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
            'Join the Revolution in Nigerian Real Estate',
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.bold,
              color: Colors.blue,
            ),
            textAlign: TextAlign.center,
          ),
          SizedBox(height: 16),
          Text(
            'We\'re building Nigeria\'s most trusted digital marketplace for residential property. Join us in making house hunting safe, fast, and reliable for millions of Nigerians.',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 16, height: 1.5),
          ),
        ],
      ),
    );
  }

  // Why Join Houserite Section
  Widget _buildWhyJoinSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildSectionTitle('Why Join Houserite?'),
        _buildFeatureCard(
          icon: Icons.rocket_launch,
          title: 'Massive Impact',
          description: 'Transform how Nigerians find homes in one of Africa\'s largest real estate markets',
        ),
        _buildFeatureCard(
          icon: Icons.attach_money,
          title: 'Growth & Equity',
          description: 'Competitive salaries + equity options for early team members',
        ),
        _buildFeatureCard(
          icon: Icons.people,
          title: 'Founding Team',
          description: 'Work directly with founders and shape company culture from the ground up',
        ),
        _buildFeatureCard(
          icon: Icons.location_city,
          title: 'Multi-City Expansion',
          description: 'Opportunities across Lagos, Abuja, Port Harcourt, Ibadan, and Abeokuta',
        ),
      ],
    );
  }

  // Current Openings Section
  Widget _buildCurrentOpeningsSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildSectionTitle('Current Openings'),

        // Dynamic Jobs from database
        StreamBuilder<List<Map<String, dynamic>>>(
          stream: supabase
              .from('jobs')
              .stream(primaryKey: ['id'])
              .eq('is_active', true)
              .order('created_at', ascending: false)
              .map((list) => list.cast<Map<String, dynamic>>()),
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return const Center(child: CircularProgressIndicator());
            }

            if (snapshot.hasError) {
              debugPrint('Jobs stream error: ${snapshot.error}');
              return _buildErrorState('Error loading jobs: ${snapshot.error}');
            }

            if (!snapshot.hasData || snapshot.data!.isEmpty) {
              return _buildNoJobsState();
            }

            final jobs = snapshot.data!;

            return Column(
              children: jobs.map((job) => _buildDynamicJobOpening(job)).toList(),
            );
          },
        ),
      ],
    );
  }

  // Application Process Section
  Widget _buildApplicationProcessSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildSectionTitle('Application Process'),
        _buildProcessStep('1. Application Review', 'Submit your CV and portfolio'),
        _buildProcessStep('2. Skills Assessment', 'Role-specific task or challenge'),
        _buildProcessStep('3. Screening Call', '30-minute chat with our team'),
        _buildProcessStep('4. Final Interview', 'Meet the founding team'),
        _buildProcessStep('5. Offer', 'Welcome to Houserite!'),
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
            'Ready to Apply?',
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 8),
          const Text(
            'Send your CV and cover letter to:',
            style: TextStyle(fontSize: 16),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              const Icon(Icons.email, color: Colors.blue),
              const SizedBox(width: 8),
              GestureDetector(
                onTap: _launchEmailApplication,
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
            'Please specify the role you\'re applying for in the subject line.',
            style: TextStyle(fontStyle: FontStyle.italic),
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

  Widget _buildDynamicJobOpening(Map<String, dynamic> job) {
    // Safely handle requirements which might be List<dynamic> or null
    List<String> requirements = [];
    if (job['requirements'] != null) {
      if (job['requirements'] is List) {
        requirements = (job['requirements'] as List).map((req) => req.toString()).toList();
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
              job['title']?.toString() ?? 'Job Title',
              style: const TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: Colors.blue,
              ),
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                Icon(Icons.location_on, size: 16, color: Colors.grey[600]),
                const SizedBox(width: 4),
                Text(
                    job['location']?.toString() ?? 'Location not specified',
                    style: TextStyle(color: Colors.grey[600])
                ),
                const SizedBox(width: 16),
                Icon(Icons.work, size: 16, color: Colors.grey[600]),
                const SizedBox(width: 4),
                Text(
                    job['type']?.toString() ?? 'Full-time',
                    style: TextStyle(color: Colors.grey[600])
                ),
              ],
            ),
            if (job['salary'] != null) ...[
              const SizedBox(height: 4),
              Row(
                children: [
                  Icon(Icons.attach_money, size: 16, color: Colors.grey[600]),
                  const SizedBox(width: 4),
                  Text(
                    job['salary']!,
                    style: TextStyle(color: Colors.grey[600]),
                  ),
                ],
              ),
            ],
            const SizedBox(height: 12),
            Text(
                job['description']?.toString() ?? 'No description available',
                style: const TextStyle(height: 1.5)
            ),

            // Show requirements if available
            if (requirements.isNotEmpty)
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const SizedBox(height: 8),
                  const Text(
                    'Requirements:',
                    style: TextStyle(fontWeight: FontWeight.bold),
                  ),
                  ...requirements.map((req) =>
                      Padding(
                        padding: const EdgeInsets.only(left: 8.0),
                        child: Text('• $req', style: const TextStyle(fontSize: 14)),
                      )
                  ),
                ],
              ),

            const SizedBox(height: 12),
            Align(
              alignment: Alignment.centerRight,
              child: ElevatedButton(
                onPressed: () => _applyForJob(job['title']?.toString() ?? 'Unknown Position'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.blue[700],
                  foregroundColor: Colors.white,
                ),
                child: const Text('Apply for this Role'),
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

  Widget _buildNoJobsState() {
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
            'No current openings',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: Colors.grey,
            ),
          ),
          const SizedBox(height: 8),
          const Text(
            'Check back later for new opportunities',
            textAlign: TextAlign.center,
            style: TextStyle(color: Colors.grey),
          ),
        ],
      ),
    );
  }

  // Action Methods
  void _launchEmailApplication() {
    final Uri emailLaunchUri = Uri(
      scheme: 'mailto',
      path: 'houseriteservices@gmail.com',
      queryParameters: {
        'subject': 'Job Application - Houserite Careers',
      },
    );

    // You'll need to use url_launcher package for this
    // _launchUrl(emailLaunchUri.toString());
  }

  void _applyForJob(String jobTitle) {
    final Uri emailLaunchUri = Uri(
      scheme: 'mailto',
      path: 'houseriteservices@gmail.com',
      queryParameters: {
        'subject': 'Application for $jobTitle - Houserite Careers',
      },
    );

    // You'll need to use url_launcher package for this
    // _launchUrl(emailLaunchUri.toString());
  }
}