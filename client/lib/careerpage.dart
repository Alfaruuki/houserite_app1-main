import 'package:flutter/material.dart';
import 'package:houseriteapp/Service/api_service.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:share_plus/share_plus.dart';

class CareersScreen extends StatefulWidget {
  const CareersScreen({super.key});

  @override
  State<CareersScreen> createState() => _CareersScreenState();
}

class _CareersScreenState extends State<CareersScreen> {
  final _secureStorage = const FlutterSecureStorage();
  String? _token;
  List<Map<String, dynamic>> _jobs = [];
  bool _isLoading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _loadToken();
  }

  Future<void> _loadToken() async {
    _token = await _secureStorage.read(key: 'auth_token');
    if (_token != null && mounted) {
      await _loadJobs();
    } else {
      setState(() => _isLoading = false);
    }
  }

  Future<void> _loadJobs() async {
    if (_token == null) return;
    
    try {
      final jobs = await ApiService.getJobs(token: _token!);
      if (mounted) {
        setState(() {
          _jobs = jobs;
          _isLoading = false;
          _error = null;
        });
      }
    } catch (e) {
      debugPrint('Error loading jobs: $e');
      if (mounted) {
        setState(() {
          _isLoading = false;
          _error = 'Failed to load job openings: ${e.toString()}';
        });
      }
    }
  }

  void _applyForJob(String jobTitle) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Please send your CV to houseriteservices@gmail.com with subject: $jobTitle'),
        duration: const Duration(seconds: 4),
      ),
    );
  }

  void _shareJob(Map<String, dynamic> job) {
    final jobTitle = job['title'] ?? 'Job';
    final location = job['location'] ?? 'Unknown';
    final jobType = job['job_type'] ?? 'Full-time';
    final description = job['description'] ?? 'No description';
    final jobId = job['id'] ?? '';
    
    // Create a link using the backend redirect service
    final jobLink = jobId.isNotEmpty 
        ? 'https://houserite.ng/jobs/$jobId' 
        : 'https://houserite.ng/careers';
    
    final shareText = '''Check out this job opening at Houserite:

📋 Position: $jobTitle
📍 Location: $location
⏰ Type: $jobType

$description

🔗 View & Apply: $jobLink''';
    
    Share.share(shareText, subject: 'Houserite Job Opening: $jobTitle');
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return Scaffold(
        appBar: AppBar(
          title: const Text('Career at Houserite'),
          backgroundColor: Colors.blue[700],
          foregroundColor: Colors.white,
        ),
        body: const Center(child: CircularProgressIndicator()),
      );
    }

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
            _buildHeroSection(context),
            const SizedBox(height: 32),
            _buildWhyJoinSection(),
            const SizedBox(height: 32),
            if (_error != null)
              Padding(
                padding: const EdgeInsets.only(bottom: 16),
                child: _buildErrorState(_error!),
              ),
            _buildCurrentOpeningsSection(),
            const SizedBox(height: 32),
            _buildApplicationProcessSection(),
            const SizedBox(height: 32),
            _buildContactSection(),
            const SizedBox(height: 20),
          ],
        ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _applyForJob('General Application'),
        icon: const Icon(Icons.email),
        label: const Text('Apply Now'),
        backgroundColor: Colors.blue[700],
      ),
    );
  }

  Widget _buildHeroSection(BuildContext context) {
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
            'Join the Revolution in Nigerian Real Estate',
            style: Theme.of(context).textTheme.headlineSmall?.copyWith(
              fontWeight: FontWeight.bold,
              color: Colors.blue[800],
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 16),
          const Text(
            'We\'re building Nigeria\'s most trusted digital marketplace for residential property. Join us in making house hunting safe, fast, and reliable for millions of Nigerians.',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 16, height: 1.5),
          ),
        ],
      ),
    );
  }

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

  Widget _buildCurrentOpeningsSection() {
    if (_jobs.isEmpty) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildSectionTitle('Current Openings'),
          Container(
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              color: Colors.grey[50],
              borderRadius: BorderRadius.circular(8),
            ),
            child: Center(
              child: Column(
                children: [
                  Icon(Icons.work_outline, size: 48, color: Colors.grey[400]),
                  const SizedBox(height: 16),
                  const Text(
                    'No current job openings at the moment',
                    style: TextStyle(
                      fontSize: 16,
                      color: Colors.grey,
                    ),
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    'Check back soon or email us at houseriteservices@gmail.com',
                    style: TextStyle(
                      fontSize: 14,
                      color: Colors.grey,
                      fontStyle: FontStyle.italic,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildSectionTitle('Current Openings (${_jobs.length})'),
        ..._jobs.map((job) => _buildJobCard(job)).toList(),
      ],
    );
  }

  Widget _buildJobCard(Map<String, dynamic> job) {
    List<String> requirements = [];
    if (job['requirements'] != null && job['requirements'] is List) {
      requirements = (job['requirements'] as List).map((r) => r.toString()).toList();
    }

    return Card(
      margin: const EdgeInsets.only(bottom: 16),
      elevation: 2,
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              job['title'] ?? 'Job Title',
              style: const TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: Colors.blue,
              ),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Icon(Icons.location_on, size: 16, color: Colors.grey[600]),
                const SizedBox(width: 6),
                Text(
                  job['location'] ?? 'Location TBA',
                  style: TextStyle(color: Colors.grey[700]),
                ),
                const SizedBox(width: 16),
                Icon(Icons.work, size: 16, color: Colors.grey[600]),
                const SizedBox(width: 6),
                Text(
                  job['job_type'] ?? 'Full-time',
                  style: TextStyle(color: Colors.grey[700]),
                ),
              ],
            ),
            if (job['salary_range'] != null) ...[
              const SizedBox(height: 6),
              Row(
                children: [
                  Icon(Icons.attach_money, size: 16, color: Colors.grey[600]),
                  const SizedBox(width: 6),
                  Text(
                    job['salary_range'],
                    style: TextStyle(color: Colors.grey[700]),
                  ),
                ],
              ),
            ],
            const SizedBox(height: 12),
            Text(
              job['description'] ?? 'No description',
              style: const TextStyle(fontSize: 14, height: 1.6),
            ),
            if (requirements.isNotEmpty) ...[
              const SizedBox(height: 12),
              const Text(
                'Requirements:',
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
              ),
              const SizedBox(height: 6),
              ...requirements.map((req) => Padding(
                padding: const EdgeInsets.only(left: 8, bottom: 4),
                child: Text(
                  '• $req',
                  style: const TextStyle(fontSize: 13),
                ),
              )).toList(),
            ],
            const SizedBox(height: 12),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                IconButton(
                  icon: const Icon(Icons.share, color: Colors.blue),
                  tooltip: 'Share this job',
                  onPressed: () => _shareJob(job),
                ),
                ElevatedButton(
                  onPressed: () => _applyForJob(job['title'] ?? 'Position'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.blue[700],
                    foregroundColor: Colors.white,
                  ),
                  child: const Text('Apply'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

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
          const SizedBox(height: 12),
          const Text(
            'Send your CV and cover letter to:',
            style: TextStyle(fontSize: 16),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              const Icon(Icons.email, color: Colors.blue),
              const SizedBox(width: 8),
              const Text(
                'houseriteservices@gmail.com',
                style: TextStyle(
                  color: Colors.blue,
                  fontSize: 16,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          const Text(
            'Please specify the role you\'re applying for in the subject line.',
            style: TextStyle(fontSize: 14, fontStyle: FontStyle.italic, color: Colors.grey),
          ),
        ],
      ),
    );
  }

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
                    style: const TextStyle(height: 1.4, fontSize: 14),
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
                Text(
                  description,
                  style: const TextStyle(fontSize: 14, color: Colors.grey),
                ),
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
        color: Colors.orange[50],
        border: Border.all(color: Colors.orange[300]!),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        children: [
          Icon(Icons.warning_amber, color: Colors.orange[700]),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              message,
              style: TextStyle(color: Colors.orange[700], fontSize: 14),
            ),
          ),
        ],
      ),
    );
  }
}
