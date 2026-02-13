import 'package:flutter/material.dart';
import 'package:houseriteapp/Service/api_service.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

class AdminCareersManagement extends StatefulWidget {
  const AdminCareersManagement({super.key});

  @override
  State<AdminCareersManagement> createState() => _AdminCareersManagementState();
}

class _AdminCareersManagementState extends State<AdminCareersManagement> {
  int _currentTab = 0;
  final List<String> _tabs = ['Jobs', 'Internships'];
  final _secureStorage = const FlutterSecureStorage();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Manage Careers'),
        backgroundColor: Colors.blue[700],
      ),
      body: Column(
        children: [
          // Tab Bar
          Container(
            decoration: BoxDecoration(
              border: Border(bottom: BorderSide(color: Colors.grey.shade300)),
            ),
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: _tabs.asMap().entries.map((entry) {
                  final index = entry.key;
                  final title = entry.value;
                  return Padding(
                    padding: const EdgeInsets.all(8.0),
                    child: ChoiceChip(
                      label: Text(title),
                      selected: _currentTab == index,
                      onSelected: (selected) {
                        setState(() {
                          _currentTab = index;
                        });
                      },
                    ),
                  );
                }).toList(),
              ),
            ),
          ),

          // Tab Content
          Expanded(
            child: IndexedStack(
              index: _currentTab,
              children: [
                JobsManagement(secureStorage: _secureStorage),
                InternshipsManagement(secureStorage: _secureStorage),
              ],
            ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () => _showAddDialog(context),
        backgroundColor: Colors.blue[700],
        child: const Icon(Icons.add),
      ),
    );
  }

  void _showAddDialog(BuildContext context) {
    if (_currentTab == 0) {
      showDialog(
        context: context,
        builder: (context) => JobEditDialog(secureStorage: _secureStorage),
      );
    } else {
      showDialog(
        context: context,
        builder: (context) =>
            InternshipEditDialog(secureStorage: _secureStorage),
      );
    }
  }
}

// Jobs Management
class JobsManagement extends StatefulWidget {
  final FlutterSecureStorage secureStorage;
  const JobsManagement({super.key, required this.secureStorage});

  @override
  State<JobsManagement> createState() => _JobsManagementState();
}

class _JobsManagementState extends State<JobsManagement> {
  late Future<List<Map<String, dynamic>>> _jobsFuture;
  String? _token;

  @override
  void initState() {
    super.initState();
    _jobsFuture = Future.value([]);
    _loadToken();
  }

  Future<void> _loadToken() async {
    _token = await widget.secureStorage.read(key: 'auth_token');
    if (_token != null && mounted) {
      setState(() {
        _jobsFuture = ApiService.getJobs(token: _token!);
      });
    }
  }

  void _refreshJobs() {
    if (_token != null && mounted) {
      setState(() {
        _jobsFuture = ApiService.getJobs(token: _token!);
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          decoration: BoxDecoration(
            color: Colors.grey[50],
            border: Border(bottom: BorderSide(color: Colors.grey.shade300)),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'Job Openings',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: Colors.blue,
                ),
              ),
              IconButton(
                icon: const Icon(Icons.refresh, size: 20),
                onPressed: _refreshJobs,
                tooltip: 'Refresh jobs',
              ),
            ],
          ),
        ),
        Expanded(
          child: FutureBuilder<List<Map<String, dynamic>>>(
            future: _jobsFuture,
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) {
                return const Center(child: CircularProgressIndicator());
              }

              if (snapshot.hasError) {
                return Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        Icons.error_outline,
                        size: 64,
                        color: Colors.red[400],
                      ),
                      const SizedBox(height: 16),
                      Text(
                        'Error loading jobs',
                        style: TextStyle(
                          fontSize: 16,
                          color: Colors.red[700],
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        '${snapshot.error}',
                        textAlign: TextAlign.center,
                        style: const TextStyle(color: Colors.grey),
                      ),
                      const SizedBox(height: 16),
                      ElevatedButton.icon(
                        onPressed: _refreshJobs,
                        icon: const Icon(Icons.refresh),
                        label: const Text('Try Again'),
                      ),
                    ],
                  ),
                );
              }

              if (!snapshot.hasData || snapshot.data!.isEmpty) {
                return const Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.work_outline, size: 64, color: Colors.grey),
                      SizedBox(height: 16),
                      Text(
                        'No jobs yet',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                          color: Colors.grey,
                        ),
                      ),
                      SizedBox(height: 8),
                      Text(
                        'Click the + button to add a job',
                        style: TextStyle(color: Colors.grey),
                      ),
                    ],
                  ),
                );
              }

              final jobs = snapshot.data!;
              return ListView.builder(
                padding: const EdgeInsets.all(16),
                itemCount: jobs.length,
                itemBuilder: (context, index) {
                  final job = jobs[index];
                  return _buildJobCard(context, job);
                },
              );
            },
          ),
        ),
      ],
    );
  }

  Widget _buildJobCard(BuildContext context, Map<String, dynamic> job) {
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      elevation: 2,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    job['title'] ?? 'No Title',
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: Colors.blue,
                    ),
                  ),
                ),
                PopupMenuButton<String>(
                  onSelected: (value) {
                    if (value == 'edit') {
                      showDialog(
                        context: context,
                        builder: (context) => JobEditDialog(
                          job: job,
                          secureStorage: widget.secureStorage,
                        ),
                      ).then((_) => _refreshJobs());
                    } else if (value == 'delete') {
                      _deleteJob(job['id']);
                    }
                  },
                  itemBuilder: (BuildContext context) => [
                    const PopupMenuItem(value: 'edit', child: Text('Edit')),
                    const PopupMenuItem(
                      value: 'delete',
                      child: Text(
                        'Delete',
                        style: TextStyle(color: Colors.red),
                      ),
                    ),
                  ],
                ),
              ],
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                Icon(Icons.location_on, size: 16, color: Colors.grey[600]),
                const SizedBox(width: 4),
                Text(job['location'] ?? 'Not specified'),
              ],
            ),
            const SizedBox(height: 4),
            Row(
              children: [
                Icon(Icons.work, size: 16, color: Colors.grey[600]),
                const SizedBox(width: 4),
                Text(job['job_type'] ?? 'Full-time'),
              ],
            ),
            if (job['salary_range'] != null) ...[
              const SizedBox(height: 4),
              Row(
                children: [
                  Icon(Icons.attach_money, size: 16, color: Colors.grey[600]),
                  const SizedBox(width: 4),
                  Text(job['salary_range']),
                ],
              ),
            ],
            const SizedBox(height: 8),
            Text(
              job['description'] ?? 'No description',
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontSize: 14),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _deleteJob(String jobId) async {
    final confirmed =
        await showDialog<bool>(
          context: context,
          builder: (context) => AlertDialog(
            title: const Text('Delete Job'),
            content: const Text(
              'Are you sure you want to delete this job posting?',
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context, false),
                child: const Text('Cancel'),
              ),
              TextButton(
                onPressed: () => Navigator.pop(context, true),
                child: const Text(
                  'Delete',
                  style: TextStyle(color: Colors.red),
                ),
              ),
            ],
          ),
        ) ??
        false;

    if (!confirmed || !mounted) return;

    try {
      if (_token == null) return;
      await ApiService.deleteCareer(careerId: jobId, token: _token!);
      _refreshJobs();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Job deleted successfully')),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Error deleting job: $e')));
      }
    }
  }
}

// Internships Management
class InternshipsManagement extends StatefulWidget {
  final FlutterSecureStorage secureStorage;
  const InternshipsManagement({super.key, required this.secureStorage});

  @override
  State<InternshipsManagement> createState() => _InternshipsManagementState();
}

class _InternshipsManagementState extends State<InternshipsManagement> {
  late Future<List<Map<String, dynamic>>> _internshipsFuture;
  String? _token;

  @override
  void initState() {
    super.initState();
    _internshipsFuture = Future.value([]);
    _loadToken();
  }

  Future<void> _loadToken() async {
    _token = await widget.secureStorage.read(key: 'auth_token');
    if (_token != null && mounted) {
      setState(() {
        _internshipsFuture = ApiService.getInternships(token: _token!);
      });
    }
  }

  void _refreshInternships() {
    if (_token != null && mounted) {
      setState(() {
        _internshipsFuture = ApiService.getInternships(token: _token!);
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          decoration: BoxDecoration(
            color: Colors.grey[50],
            border: Border(bottom: BorderSide(color: Colors.grey.shade300)),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'Internship Programs',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: Colors.blue,
                ),
              ),
              IconButton(
                icon: const Icon(Icons.refresh, size: 20),
                onPressed: _refreshInternships,
                tooltip: 'Refresh internships',
              ),
            ],
          ),
        ),
        Expanded(
          child: FutureBuilder<List<Map<String, dynamic>>>(
            future: _internshipsFuture,
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) {
                return const Center(child: CircularProgressIndicator());
              }

              if (snapshot.hasError) {
                return Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        Icons.error_outline,
                        size: 64,
                        color: Colors.red[400],
                      ),
                      const SizedBox(height: 16),
                      Text(
                        'Error loading internships',
                        style: TextStyle(
                          fontSize: 16,
                          color: Colors.red[700],
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        '${snapshot.error}',
                        textAlign: TextAlign.center,
                        style: const TextStyle(color: Colors.grey),
                      ),
                      const SizedBox(height: 16),
                      ElevatedButton.icon(
                        onPressed: _refreshInternships,
                        icon: const Icon(Icons.refresh),
                        label: const Text('Try Again'),
                      ),
                    ],
                  ),
                );
              }

              if (!snapshot.hasData || snapshot.data!.isEmpty) {
                return const Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.school_outlined, size: 64, color: Colors.grey),
                      SizedBox(height: 16),
                      Text(
                        'No internships yet',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                          color: Colors.grey,
                        ),
                      ),
                      SizedBox(height: 8),
                      Text(
                        'Click the + button to add an internship',
                        style: TextStyle(color: Colors.grey),
                      ),
                    ],
                  ),
                );
              }

              final internships = snapshot.data!;
              return ListView.builder(
                padding: const EdgeInsets.all(16),
                itemCount: internships.length,
                itemBuilder: (context, index) {
                  final internship = internships[index];
                  return _buildInternshipCard(context, internship);
                },
              );
            },
          ),
        ),
      ],
    );
  }

  Widget _buildInternshipCard(
    BuildContext context,
    Map<String, dynamic> internship,
  ) {
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      elevation: 2,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    internship['title'] ?? 'No Title',
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: Colors.blue,
                    ),
                  ),
                ),
                PopupMenuButton<String>(
                  onSelected: (value) {
                    if (value == 'edit') {
                      showDialog(
                        context: context,
                        builder: (context) => InternshipEditDialog(
                          internship: internship,
                          secureStorage: widget.secureStorage,
                        ),
                      ).then((_) => _refreshInternships());
                    } else if (value == 'delete') {
                      _deleteInternship(internship['id']);
                    }
                  },
                  itemBuilder: (BuildContext context) => [
                    const PopupMenuItem(value: 'edit', child: Text('Edit')),
                    const PopupMenuItem(
                      value: 'delete',
                      child: Text(
                        'Delete',
                        style: TextStyle(color: Colors.red),
                      ),
                    ),
                  ],
                ),
              ],
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                Icon(Icons.location_on, size: 16, color: Colors.grey[600]),
                const SizedBox(width: 4),
                Text(internship['location'] ?? 'Not specified'),
              ],
            ),
            const SizedBox(height: 4),
            Row(
              children: [
                Icon(Icons.schedule, size: 16, color: Colors.grey[600]),
                const SizedBox(width: 4),
                Text(internship['duration'] ?? 'Not specified'),
              ],
            ),
            if (internship['stipend'] != null) ...[
              const SizedBox(height: 4),
              Row(
                children: [
                  Icon(Icons.attach_money, size: 16, color: Colors.grey[600]),
                  const SizedBox(width: 4),
                  Text(internship['stipend']),
                ],
              ),
            ],
            const SizedBox(height: 8),
            Text(
              internship['description'] ?? 'No description',
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontSize: 14),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _deleteInternship(String internshipId) async {
    final confirmed =
        await showDialog<bool>(
          context: context,
          builder: (context) => AlertDialog(
            title: const Text('Delete Internship'),
            content: const Text(
              'Are you sure you want to delete this internship program?',
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context, false),
                child: const Text('Cancel'),
              ),
              TextButton(
                onPressed: () => Navigator.pop(context, true),
                child: const Text(
                  'Delete',
                  style: TextStyle(color: Colors.red),
                ),
              ),
            ],
          ),
        ) ??
        false;

    if (!confirmed || !mounted) return;

    try {
      if (_token == null) return;
      await ApiService.deleteCareer(careerId: internshipId, token: _token!);
      _refreshInternships();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Internship deleted successfully')),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error deleting internship: $e')),
        );
      }
    }
  }
}

// Job Edit Dialog
class JobEditDialog extends StatefulWidget {
  final Map<String, dynamic>? job;
  final FlutterSecureStorage secureStorage;

  const JobEditDialog({super.key, this.job, required this.secureStorage});

  @override
  State<JobEditDialog> createState() => _JobEditDialogState();
}

class _JobEditDialogState extends State<JobEditDialog> {
  final _formKey = GlobalKey<FormState>();
  final _titleController = TextEditingController();
  final _locationController = TextEditingController();
  final _salaryController = TextEditingController();
  final _jobTypeController = TextEditingController();
  final _descriptionController = TextEditingController();
  final _reqController = TextEditingController();
  final List<String> _requirements = [];
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    if (widget.job != null) {
      _titleController.text = widget.job!['title'] ?? '';
      _locationController.text = widget.job!['location'] ?? '';
      _salaryController.text = widget.job!['salary_range'] ?? '';
      _jobTypeController.text = widget.job!['job_type'] ?? 'Full-time';
      _descriptionController.text = widget.job!['description'] ?? '';
      if (widget.job!['requirements'] is List) {
        _requirements.addAll(List<String>.from(widget.job!['requirements']));
      }
    }
  }

  @override
  void dispose() {
    _titleController.dispose();
    _locationController.dispose();
    _salaryController.dispose();
    _jobTypeController.dispose();
    _descriptionController.dispose();
    _reqController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(widget.job == null ? 'Add Job' : 'Edit Job'),
      content: SingleChildScrollView(
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextFormField(
                controller: _titleController,
                decoration: const InputDecoration(labelText: 'Job Title *'),
                validator: (value) =>
                    value?.isEmpty == true ? 'Required' : null,
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _locationController,
                decoration: const InputDecoration(labelText: 'Location *'),
                validator: (value) =>
                    value?.isEmpty == true ? 'Required' : null,
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _jobTypeController,
                decoration: const InputDecoration(
                  labelText: 'Job Type (e.g., Full-time)',
                ),
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _salaryController,
                decoration: const InputDecoration(
                  labelText: 'Salary Range (optional)',
                ),
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _descriptionController,
                decoration: const InputDecoration(labelText: 'Description *'),
                maxLines: 3,
                validator: (value) =>
                    value?.isEmpty == true ? 'Required' : null,
              ),
              const SizedBox(height: 12),
              Text(
                'Requirements (${_requirements.length})',
                style: const TextStyle(fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(
                    child: TextFormField(
                      controller: _reqController,
                      decoration: const InputDecoration(
                        hintText: 'Add requirement',
                        isDense: true,
                      ),
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.add, color: Colors.blue),
                    onPressed: _addRequirement,
                  ),
                ],
              ),
              ..._requirements.map(
                (req) => Padding(
                  padding: const EdgeInsets.symmetric(vertical: 4),
                  child: Row(
                    children: [
                      Expanded(child: Text('• $req')),
                      IconButton(
                        icon: const Icon(
                          Icons.close,
                          size: 18,
                          color: Colors.red,
                        ),
                        onPressed: () =>
                            setState(() => _requirements.remove(req)),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: _isSaving ? null : () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        ElevatedButton(
          onPressed: _isSaving ? null : _saveJob,
          child: _isSaving
              ? const SizedBox(
                  width: 16,
                  height: 16,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : const Text('Save'),
        ),
      ],
    );
  }

  void _addRequirement() {
    if (_reqController.text.trim().isNotEmpty) {
      setState(() {
        _requirements.add(_reqController.text.trim());
        _reqController.clear();
      });
    }
  }

  Future<void> _saveJob() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isSaving = true);

    try {
      final token = await widget.secureStorage.read(key: 'auth_token');
      if (token == null) throw Exception('Authentication token not found');

      if (widget.job == null) {
        // Create new job
        await ApiService.createJob(
          title: _titleController.text.trim(),
          description: _descriptionController.text.trim(),
          location: _locationController.text.trim(),
          jobType: _jobTypeController.text.trim().isNotEmpty
              ? _jobTypeController.text.trim()
              : 'Full-time',
          salaryRange: _salaryController.text.trim().isNotEmpty
              ? _salaryController.text.trim()
              : null,
          requirements: _requirements,
          token: token,
        );
      } else {
        // Update existing job
        await ApiService.updateCareer(
          careerId: widget.job!['id'],
          updateData: {
            'title': _titleController.text.trim(),
            'description': _descriptionController.text.trim(),
            'location': _locationController.text.trim(),
            'job_type': _jobTypeController.text.trim().isNotEmpty
                ? _jobTypeController.text.trim()
                : 'Full-time',
            'salary_range': _salaryController.text.trim().isNotEmpty
                ? _salaryController.text.trim()
                : null,
            'requirements': _requirements,
          },
          token: token,
        );
      }

      if (mounted) {
        Navigator.pop(context);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(widget.job == null ? 'Job created' : 'Job updated'),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Error: $e')));
      }
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }
}

// Internship Edit Dialog
class InternshipEditDialog extends StatefulWidget {
  final Map<String, dynamic>? internship;
  final FlutterSecureStorage secureStorage;

  const InternshipEditDialog({
    super.key,
    this.internship,
    required this.secureStorage,
  });

  @override
  State<InternshipEditDialog> createState() => _InternshipEditDialogState();
}

class _InternshipEditDialogState extends State<InternshipEditDialog> {
  final _formKey = GlobalKey<FormState>();
  final _titleController = TextEditingController();
  final _locationController = TextEditingController();
  final _durationController = TextEditingController();
  final _stipendController = TextEditingController();
  final _descriptionController = TextEditingController();
  final _reqController = TextEditingController();
  final List<String> _requirements = [];
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    if (widget.internship != null) {
      _titleController.text = widget.internship!['title'] ?? '';
      _locationController.text = widget.internship!['location'] ?? '';
      _durationController.text = widget.internship!['duration'] ?? '';
      _stipendController.text = widget.internship!['stipend'] ?? '';
      _descriptionController.text = widget.internship!['description'] ?? '';
      if (widget.internship!['requirements'] is List) {
        _requirements.addAll(
          List<String>.from(widget.internship!['requirements']),
        );
      }
    }
  }

  @override
  void dispose() {
    _titleController.dispose();
    _locationController.dispose();
    _durationController.dispose();
    _stipendController.dispose();
    _descriptionController.dispose();
    _reqController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(
        widget.internship == null ? 'Add Internship' : 'Edit Internship',
      ),
      content: SingleChildScrollView(
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextFormField(
                controller: _titleController,
                decoration: const InputDecoration(labelText: 'Program Title *'),
                validator: (value) =>
                    value?.isEmpty == true ? 'Required' : null,
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _locationController,
                decoration: const InputDecoration(labelText: 'Location *'),
                validator: (value) =>
                    value?.isEmpty == true ? 'Required' : null,
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _durationController,
                decoration: const InputDecoration(
                  labelText: 'Duration (e.g., 3 months)',
                ),
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _stipendController,
                decoration: const InputDecoration(
                  labelText: 'Stipend (optional)',
                ),
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _descriptionController,
                decoration: const InputDecoration(labelText: 'Description *'),
                maxLines: 3,
                validator: (value) =>
                    value?.isEmpty == true ? 'Required' : null,
              ),
              const SizedBox(height: 12),
              Text(
                'Requirements (${_requirements.length})',
                style: const TextStyle(fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(
                    child: TextFormField(
                      controller: _reqController,
                      decoration: const InputDecoration(
                        hintText: 'Add requirement',
                        isDense: true,
                      ),
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.add, color: Colors.blue),
                    onPressed: _addRequirement,
                  ),
                ],
              ),
              ..._requirements.map(
                (req) => Padding(
                  padding: const EdgeInsets.symmetric(vertical: 4),
                  child: Row(
                    children: [
                      Expanded(child: Text('• $req')),
                      IconButton(
                        icon: const Icon(
                          Icons.close,
                          size: 18,
                          color: Colors.red,
                        ),
                        onPressed: () =>
                            setState(() => _requirements.remove(req)),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: _isSaving ? null : () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        ElevatedButton(
          onPressed: _isSaving ? null : _saveInternship,
          child: _isSaving
              ? const SizedBox(
                  width: 16,
                  height: 16,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : const Text('Save'),
        ),
      ],
    );
  }

  void _addRequirement() {
    if (_reqController.text.trim().isNotEmpty) {
      setState(() {
        _requirements.add(_reqController.text.trim());
        _reqController.clear();
      });
    }
  }

  Future<void> _saveInternship() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isSaving = true);

    try {
      final token = await widget.secureStorage.read(key: 'auth_token');
      if (token == null) throw Exception('Authentication token not found');

      if (widget.internship == null) {
        // Create new internship
        await ApiService.createInternship(
          title: _titleController.text.trim(),
          description: _descriptionController.text.trim(),
          location: _locationController.text.trim(),
          duration: _durationController.text.trim().isNotEmpty
              ? _durationController.text.trim()
              : null,
          stipend: _stipendController.text.trim().isNotEmpty
              ? _stipendController.text.trim()
              : null,
          requirements: _requirements,
          token: token,
        );
      } else {
        // Update existing internship
        await ApiService.updateCareer(
          careerId: widget.internship!['id'],
          updateData: {
            'title': _titleController.text.trim(),
            'description': _descriptionController.text.trim(),
            'location': _locationController.text.trim(),
            'duration': _durationController.text.trim().isNotEmpty
                ? _durationController.text.trim()
                : null,
            'stipend': _stipendController.text.trim().isNotEmpty
                ? _stipendController.text.trim()
                : null,
            'requirements': _requirements,
          },
          token: token,
        );
      }

      if (mounted) {
        Navigator.pop(context);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              widget.internship == null
                  ? 'Internship created'
                  : 'Internship updated',
            ),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Error: $e')));
      }
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }
}
