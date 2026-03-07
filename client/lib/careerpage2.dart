import 'package:flutter/material.dart';
import 'package:houseriteapp/Service/api_service.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:share_plus/share_plus.dart';

class InternshipScreen extends StatefulWidget {
  const InternshipScreen({super.key});

  @override
  State<InternshipScreen> createState() => _InternshipScreenState();
}

class _InternshipScreenState extends State<InternshipScreen> {
  final _secureStorage = const FlutterSecureStorage();
  String? _token;
  List<Map<String, dynamic>> _internships = [];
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
      await _loadInternships();
    } else {
      setState(() => _isLoading = false);
    }
  }

  Future<void> _loadInternships() async {
    if (_token == null) return;
    
    try {
      final internships = await ApiService.getInternships(token: _token!);
      if (mounted) {
        setState(() {
          _internships = internships;
          _isLoading = false;
          _error = null;
        });
      }
    } catch (e) {
      debugPrint('Error loading internships: $e');
      if (mounted) {
        setState(() {
          _isLoading = false;
          _error = 'Failed to load internship programs: ${e.toString()}';
        });
      }
    }
  }

  void _applyForInternship(String internshipTitle) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Please send your CV to houseriteservices@gmail.com with subject: $internshipTitle'),
        duration: const Duration(seconds: 4),
      ),
    );
  }

  void _shareInternship(Map<String, dynamic> internship) {
    final internshipTitle = internship['title'] ?? 'Internship';
    final location = internship['location'] ?? 'Unknown';
    final duration = internship['duration'] ?? 'Unknown';
    final stipend = internship['stipend'] ?? 'Not specified';
    final description = internship['description'] ?? 'No description';
    final internshipId = internship['id'] ?? '';
    
    // Create a link using the backend redirect service
    final internshipLink = internshipId.isNotEmpty 
        ? 'https://houserite.ng/internships/$internshipId' 
        : 'https://houserite.ng/internships';
    
    final shareText = '''Check out this exciting internship opportunity at Houserite:

🎓 Program: $internshipTitle
📍 Location: $location
⏱️ Duration: $duration
💰 Stipend: $stipend

$description

🔗 View & Apply: $internshipLink''';
    
    Share.share(shareText, subject: 'Houserite Internship: $internshipTitle');
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return Scaffold(
        appBar: AppBar(
          title: const Text('Internship Programs'),
          backgroundColor: Colors.blue[700],
          foregroundColor: Colors.white,
        ),
        body: const Center(child: CircularProgressIndicator()),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('Internship Programs'),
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
            _buildWhyInternSection(),
            const SizedBox(height: 32),
            if (_error != null)
              Padding(
                padding: const EdgeInsets.only(bottom: 16),
                child: _buildErrorState(_error!),
              ),
            _buildInternshipSection(),
            const SizedBox(height: 32),
            _buildBenefitsSection(),
            const SizedBox(height: 32),
            _buildContactSection(),
            const SizedBox(height: 20),
          ],
        ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _applyForInternship('General Application'),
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
            'Houserite Internship Program',
            style: Theme.of(context).textTheme.headlineSmall?.copyWith(
              fontWeight: FontWeight.bold,
              color: Colors.blue[700],
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 16),
          const Text(
            'Get hands-on experience in Nigeria\'s fastest-growing real estate tech startup. Work on real problems, learn from experienced mentors, and build something that matters.',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 16, height: 1.5),
          ),
        ],
      ),
    );
  }

  Widget _buildWhyInternSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildSectionTitle('Why Intern at Houserite?'),
        _buildFeatureCard(
          icon: Icons.school,
          title: 'Real-World Experience',
          description: 'Work on projects that impact millions of Nigerians looking for homes',
        ),
        _buildFeatureCard(
          icon: Icons.people,
          title: 'Expert Mentorship',
          description: 'Learn directly from founders and experienced engineers',
        ),
        _buildFeatureCard(
          icon: Icons.trending_up,
          title: 'Career Growth',
          description: 'Many of our interns transition to full-time roles',
        ),
        _buildFeatureCard(
          icon: Icons.payment,
          title: 'Competitive Stipend',
          description: 'Get paid fairly for your contributions',
        ),
      ],
    );
  }

  Widget _buildInternshipSection() {
    if (_internships.isEmpty) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildSectionTitle('Current Internship Programs'),
          Container(
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              color: Colors.grey[50],
              borderRadius: BorderRadius.circular(8),
            ),
            child: Center(
              child: Column(
                children: [
                  Icon(Icons.school_outlined, size: 48, color: Colors.grey[400]),
                  const SizedBox(height: 16),
                  const Text(
                    'No internship programs available at the moment',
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
        _buildSectionTitle('Current Programs (${_internships.length})'),
        ..._internships.map((internship) => _buildInternshipCard(internship)).toList(),
      ],
    );
  }

  Widget _buildInternshipCard(Map<String, dynamic> internship) {
    List<String> requirements = [];
    if (internship['requirements'] != null && internship['requirements'] is List) {
      requirements = (internship['requirements'] as List).map((r) => r.toString()).toList();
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
              internship['title'] ?? 'Internship Title',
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
                  internship['location'] ?? 'Location TBA',
                  style: TextStyle(color: Colors.grey[700]),
                ),
                const SizedBox(width: 16),
                Icon(Icons.schedule, size: 16, color: Colors.grey[600]),
                const SizedBox(width: 6),
                Text(
                  internship['duration'] ?? 'Duration TBA',
                  style: TextStyle(color: Colors.grey[700]),
                ),
              ],
            ),
            if (internship['stipend'] != null) ...[
              const SizedBox(height: 6),
              Row(
                children: [
                  Icon(Icons.attach_money, size: 16, color: Colors.grey[600]),
                  const SizedBox(width: 6),
                  Text(
                    internship['stipend'],
                    style: TextStyle(color: Colors.grey[700]),
                  ),
                ],
              ),
            ],
            const SizedBox(height: 12),
            Text(
              internship['description'] ?? 'No description',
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
                  tooltip: 'Share this internship',
                  onPressed: () => _shareInternship(internship),
                ),
                ElevatedButton(
                  onPressed: () => _applyForInternship(internship['title'] ?? 'Internship'),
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

  Widget _buildBenefitsSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildSectionTitle('Internship Benefits'),
        _buildBenefitItem('Competitive Monthly Stipend', 'Get paid fairly for your work'),
        _buildBenefitItem('Flexible Schedule', 'Arrange your internship around your studies'),
        _buildBenefitItem('Certificate of Completion', 'Professional recognition of your experience'),
        _buildBenefitItem('Networking Opportunities', 'Connect with professionals in real estate tech'),
        _buildBenefitItem('Career Guidance', 'Mentorship to help you grow'),
        _buildBenefitItem('Full-Time Consideration', 'Top performers may be offered full-time roles'),
      ],
    );
  }

  Widget _buildContactSection() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.blue[50],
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
            'Send your CV and a brief cover letter to:',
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
            'Specify the internship program you\'re applying for in the subject line.',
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
            Icon(icon, color: Colors.blue[700], size: 24),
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

  Widget _buildBenefitItem(String title, String description) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(Icons.check_circle, color: Colors.blue, size: 20),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 15,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  description,
                  style: const TextStyle(fontSize: 13, color: Colors.grey),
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
