import 'package:flutter/material.dart';
import 'package:houseriteapp/supabase_client.dart';
import 'dart:async';

class AdminCareersManagement extends StatefulWidget {
  const AdminCareersManagement({super.key});

  @override
  State<AdminCareersManagement> createState() => _AdminCareersManagementState();
}

class _AdminCareersManagementState extends State<AdminCareersManagement> {
  int _currentTab = 0;
  final List<String> _tabs = ['Jobs', 'Internships', 'Content'];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Manage Careers Content'),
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
              children: const [
                JobsManagement(),
                InternshipsManagement(),
                CareersContentManagement(),
              ],
            ),
          ),
        ],
      ),
      floatingActionButton: _buildFloatingActionButton(),
    );
  }

  Widget _buildFloatingActionButton() {
    if (_currentTab == 0) {
      return FloatingActionButton(
        onPressed: () => _showAddJobDialog(context),
        child: const Icon(Icons.add),
      );
    } else if (_currentTab == 1) {
      return FloatingActionButton(
        onPressed: () => _showAddInternshipDialog(context),
        child: const Icon(Icons.add),
      );
    } else {
      return FloatingActionButton(
        onPressed: () => _showAccountDetailsDialog(context),
        child: const Icon(Icons.account_balance),
      );
    }
  }

  void _showAccountDetailsDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (context) => AccountDetailsEditDialog(),
    );
  }

  void _showAddJobDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (context) => JobEditDialog(),
    );
  }

  void _showAddInternshipDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (context) => InternshipEditDialog(),
    );
  }

  void _debugCheckData() async {
    try {
      final jobs = await supabase.from('jobs').select('*');
      final internships = await supabase.from('internship_programs').select('*');
      final content = await supabase.from('careers_content').select('*');

      debugPrint('=== DATABASE DEBUG INFO ===');
      debugPrint('Jobs count: ${jobs.length}');
      debugPrint('Internships count: ${internships.length}');
      debugPrint('Content count: ${content.length}');

      for (var job in jobs) {
        debugPrint('Job: ${job['title']} - Active: ${job['is_active']}');
      }

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
              'Debug: ${jobs.length} jobs, ${internships.length} internships, ${content.length} content items'
          ),
        ),
      );
    } catch (e) {
      debugPrint('Debug error: $e');
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Debug error: $e')),
      );
    }
  }
}

// Jobs Management Section with Refresh
class JobsManagement extends StatefulWidget {
  const JobsManagement({super.key});

  @override
  State<JobsManagement> createState() => _JobsManagementState();
}

class _JobsManagementState extends State<JobsManagement> {
  final StreamController<List<Map<String, dynamic>>> _streamController = StreamController.broadcast();
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    _loadJobs();
  }

  Future<void> _loadJobs() async {
    setState(() {
      _isLoading = true;
    });

    try {
      final jobs = await supabase
          .from('jobs')
          .select('*')
          .order('created_at', ascending: false);

      _streamController.add(jobs);
    } catch (e) {
      debugPrint('Error loading jobs: $e');
      _streamController.addError(e);
    } finally {
      setState(() {
        _isLoading = false;
      });
    }
  }

  @override
  void dispose() {
    _streamController.close();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        // Refresh Header
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          decoration: BoxDecoration(
            color: Colors.grey[50],
            border: Border(bottom: BorderSide(color: Colors.grey.shade300)),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Jobs (${_isLoading ? '...' : 'All'})',
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: Colors.blue,
                ),
              ),
              IconButton(
                icon: _isLoading
                    ? const SizedBox(
                  width: 16,
                  height: 16,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
                    : const Icon(Icons.refresh, size: 20),
                onPressed: _isLoading ? null : _loadJobs,
                tooltip: 'Refresh jobs',
              ),
            ],
          ),
        ),
        Expanded(
          child: StreamBuilder<List<Map<String, dynamic>>>(
            stream: _streamController.stream,
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting && !_isLoading) {
                return const Center(child: CircularProgressIndicator());
              }

              if (snapshot.hasError) {
                return Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.error_outline, size: 64, color: Colors.red[400]),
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
                        onPressed: _loadJobs,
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
                Switch(
                  value: job['is_active'] ?? true,
                  onChanged: (value) => _toggleJobStatus(job['id'], value),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                Icon(Icons.location_on, size: 16, color: Colors.grey[600]),
                const SizedBox(width: 4),
                Text(
                  job['location'] ?? 'Location not specified',
                  style: TextStyle(color: Colors.grey[600]),
                ),
                const SizedBox(width: 16),
                Icon(Icons.work, size: 16, color: Colors.grey[600]),
                const SizedBox(width: 4),
                Text(
                  job['type'] ?? 'Type not specified',
                  style: TextStyle(color: Colors.grey[600]),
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
            const SizedBox(height: 8),
            Text(
              job['description'] ?? 'No description',
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(height: 1.5),
            ),
            const SizedBox(height: 12),
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                IconButton(
                  icon: const Icon(Icons.edit, size: 20),
                  onPressed: () => _showEditJobDialog(context, job),
                ),
                IconButton(
                  icon: const Icon(Icons.delete, size: 20, color: Colors.red),
                  onPressed: () => _deleteJob(job['id']),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _toggleJobStatus(String jobId, bool isActive) async {
    try {
      await supabase
          .from('jobs')
          .update({'is_active': isActive, 'updated_at': DateTime.now().toIso8601String()})
          .eq('id', jobId);

      // Refresh the list after update
      _loadJobs();

      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Job ${isActive ? 'activated' : 'deactivated'}')),
        );
      }
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error updating job: $e')),
        );
      }
    }
  }

  Future<void> _deleteJob(String jobId) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete Job'),
        content: const Text('Are you sure you want to delete this job posting?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Delete', style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      try {
        await supabase.from('jobs').delete().eq('id', jobId);

        // Refresh the list after deletion
        _loadJobs();

        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Job deleted successfully')),
          );
        }
      } catch (e) {
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Error deleting job: $e')),
          );
        }
      }
    }
  }

  void _showEditJobDialog(BuildContext context, Map<String, dynamic> job) {
    showDialog(
      context: context,
      builder: (context) => JobEditDialog(job: job),
    ).then((_) {
      // Refresh the list when the dialog closes (after save/cancel)
      _loadJobs();
    });
  }
}

// Job Edit/Add Dialog
class JobEditDialog extends StatefulWidget {
  final Map<String, dynamic>? job;

  const JobEditDialog({super.key, this.job});

  @override
  State<JobEditDialog> createState() => _JobEditDialogState();
}

class _JobEditDialogState extends State<JobEditDialog> {
  final _formKey = GlobalKey<FormState>();
  final _titleController = TextEditingController();
  final _locationController = TextEditingController();
  final _salaryController = TextEditingController();
  final _descriptionController = TextEditingController();
  String _selectedType = 'full-time';
  final List<String> _requirements = [];
  final List<String> _responsibilities = [];
  final _reqController = TextEditingController();
  final _respController = TextEditingController();

  @override
  void initState() {
    super.initState();
    if (widget.job != null) {
      _titleController.text = widget.job!['title'] ?? '';
      _locationController.text = widget.job!['location'] ?? '';
      _salaryController.text = widget.job!['salary'] ?? '';
      _descriptionController.text = widget.job!['description'] ?? '';
      _selectedType = widget.job!['type'] ?? 'full-time';
      _requirements.addAll(List<String>.from(widget.job!['requirements'] ?? []));
      _responsibilities.addAll(List<String>.from(widget.job!['responsibilities'] ?? []));
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(widget.job == null ? 'Add New Job' : 'Edit Job'),
      content: SingleChildScrollView(
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextFormField(
                controller: _titleController,
                decoration: const InputDecoration(labelText: 'Job Title'),
                validator: (value) => value?.isEmpty == true ? 'Required' : null,
              ),
              TextFormField(
                controller: _locationController,
                decoration: const InputDecoration(labelText: 'Location'),
                validator: (value) => value?.isEmpty == true ? 'Required' : null,
              ),
              TextFormField(
                controller: _salaryController,
                decoration: const InputDecoration(labelText: 'Salary/Stipend (optional)'),
              ),
              DropdownButtonFormField<String>(
                initialValue: _selectedType,
                items: const [
                  DropdownMenuItem(value: 'full-time', child: Text('Full-time')),
                  DropdownMenuItem(value: 'part-time', child: Text('Part-time')),
                  DropdownMenuItem(value: 'contract', child: Text('Contract')),
                ],
                onChanged: (value) => setState(() => _selectedType = value!),
                decoration: const InputDecoration(labelText: 'Job Type'),
              ),
              TextFormField(
                controller: _descriptionController,
                decoration: const InputDecoration(labelText: 'Description'),
                maxLines: 3,
                validator: (value) => value?.isEmpty == true ? 'Required' : null,
              ),

              // Requirements
              _buildListSection(
                'Requirements',
                _requirements,
                _reqController,
                _addRequirement,
                _removeRequirement,
              ),

              // Responsibilities
              _buildListSection(
                'Responsibilities',
                _responsibilities,
                _respController,
                _addResponsibility,
                _removeResponsibility,
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        ElevatedButton(
          onPressed: _saveJob,
          child: const Text('Save'),
        ),
      ],
    );
  }

  Widget _buildListSection(
      String title,
      List<String> items,
      TextEditingController controller,
      VoidCallback onAdd,
      Function(int) onRemove,
      ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(title, style: const TextStyle(fontWeight: FontWeight.bold)),
        const SizedBox(height: 8),
        Row(
          children: [
            Expanded(
              child: TextFormField(
                controller: controller,
                decoration: InputDecoration(
                  hintText: 'Add $title',
                  border: const OutlineInputBorder(),
                ),
              ),
            ),
            const SizedBox(width: 8),
            IconButton(
              icon: const Icon(Icons.add),
              onPressed: onAdd,
            ),
          ],
        ),
        const SizedBox(height: 8),
        ...items.asMap().entries.map((entry) {
          final index = entry.key;
          final item = entry.value;
          return ListTile(
            dense: true,
            contentPadding: EdgeInsets.zero,
            title: Text('• $item'),
            trailing: IconButton(
              icon: const Icon(Icons.remove, size: 16),
              onPressed: () => onRemove(index),
            ),
          );
        }),
      ],
    );
  }

  void _addRequirement() {
    if (_reqController.text.isNotEmpty) {
      setState(() {
        _requirements.add(_reqController.text);
        _reqController.clear();
      });
    }
  }

  void _removeRequirement(int index) {
    setState(() {
      _requirements.removeAt(index);
    });
  }

  void _addResponsibility() {
    if (_respController.text.isNotEmpty) {
      setState(() {
        _responsibilities.add(_respController.text);
        _respController.clear();
      });
    }
  }

  void _removeResponsibility(int index) {
    setState(() {
      _responsibilities.removeAt(index);
    });
  }

  Future<void> _saveJob() async {
    if (_formKey.currentState!.validate()) {
      try {
        final jobData = {
          'title': _titleController.text,
          'location': _locationController.text,
          'salary': _salaryController.text.isNotEmpty ? _salaryController.text : null,
          'type': _selectedType,
          'description': _descriptionController.text,
          'requirements': _requirements,
          'responsibilities': _responsibilities,
          'updated_at': DateTime.now().toIso8601String(),
        };

        if (widget.job == null) {
          await supabase.from('jobs').insert(jobData);
        } else {
          await supabase
              .from('jobs')
              .update(jobData)
              .eq('id', widget.job!['id']);
        }

        if (context.mounted) {
          Navigator.pop(context);
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Job ${widget.job == null ? 'added' : 'updated'} successfully'),
            ),
          );
        }
      } catch (e) {
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Error saving job: $e')),
          );
        }
      }
    }
  }

  @override
  void dispose() {
    _titleController.dispose();
    _locationController.dispose();
    _salaryController.dispose();
    _descriptionController.dispose();
    _reqController.dispose();
    _respController.dispose();
    super.dispose();
  }
}

// Internships Management with Refresh
class InternshipsManagement extends StatefulWidget {
  const InternshipsManagement({super.key});

  @override
  State<InternshipsManagement> createState() => _InternshipsManagementState();
}

class _InternshipsManagementState extends State<InternshipsManagement> {
  final StreamController<List<Map<String, dynamic>>> _streamController = StreamController.broadcast();
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    _loadInternships();
  }

  Future<void> _loadInternships() async {
    setState(() {
      _isLoading = true;
    });

    try {
      final internships = await supabase
          .from('internship_programs')
          .select('*')
          .order('created_at', ascending: false);

      _streamController.add(internships);
    } catch (e) {
      debugPrint('Error loading internships: $e');
      _streamController.addError(e);
    } finally {
      setState(() {
        _isLoading = false;
      });
    }
  }

  @override
  void dispose() {
    _streamController.close();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        // Refresh Header
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          decoration: BoxDecoration(
            color: Colors.grey[50],
            border: Border(bottom: BorderSide(color: Colors.grey.shade300)),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Internships (${_isLoading ? '...' : 'All'})',
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: Colors.blue,
                ),
              ),
              IconButton(
                icon: _isLoading
                    ? const SizedBox(
                  width: 16,
                  height: 16,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
                    : const Icon(Icons.refresh, size: 20),
                onPressed: _isLoading ? null : _loadInternships,
                tooltip: 'Refresh internships',
              ),
            ],
          ),
        ),
        Expanded(
          child: StreamBuilder<List<Map<String, dynamic>>>(
            stream: _streamController.stream,
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting && !_isLoading) {
                return const Center(child: CircularProgressIndicator());
              }

              if (snapshot.hasError) {
                return Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.error_outline, size: 64, color: Colors.red[400]),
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
                        onPressed: _loadInternships,
                        icon: const Icon(Icons.refresh),
                        label: const Text('Try Again'),
                      ),
                    ],
                  ),
                );
              }

              final internships = snapshot.data ?? [];

              if (internships.isEmpty) {
                return const Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.work_outline, size: 64, color: Colors.grey),
                      SizedBox(height: 16),
                      Text(
                        'No internship programs yet',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                          color: Colors.grey,
                        ),
                      ),
                      SizedBox(height: 8),
                      Text(
                        'Click the + button to add one',
                        style: TextStyle(color: Colors.grey),
                      ),
                    ],
                  ),
                );
              }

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

  Widget _buildInternshipCard(BuildContext context, Map<String, dynamic> internship) {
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
                Switch(
                  value: internship['is_active'] ?? true,
                  onChanged: (value) => _toggleInternshipStatus(internship['id'], value),
                ),
              ],
            ),
            const SizedBox(height: 8),

            // Internship details
            Row(
              children: [
                Icon(Icons.schedule, size: 16, color: Colors.grey[600]),
                const SizedBox(width: 4),
                Text(
                  internship['duration'] ?? 'Duration not specified',
                  style: TextStyle(color: Colors.grey[600]),
                ),
                const SizedBox(width: 16),
                Icon(Icons.location_on, size: 16, color: Colors.grey[600]),
                const SizedBox(width: 4),
                Text(
                  internship['location'] ?? 'Location not specified',
                  style: TextStyle(color: Colors.grey[600]),
                ),
              ],
            ),

            if (internship['salary'] != null) ...[
              const SizedBox(height: 4),
              Row(
                children: [
                  Icon(Icons.attach_money, size: 16, color: Colors.grey[600]),
                  const SizedBox(width: 4),
                  Text(
                    internship['salary']!,
                    style: TextStyle(color: Colors.grey[600]),
                  ),
                ],
              ),
            ],

            const SizedBox(height: 12),
            Text(
              internship['description'] ?? 'No description',
              style: const TextStyle(height: 1.5),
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
                  const SizedBox(height: 4),
                  ...requirements.map((req) =>
                      Padding(
                        padding: const EdgeInsets.only(left: 8.0, bottom: 2),
                        child: Text('• $req', style: const TextStyle(fontSize: 14)),
                      )
                  ),
                ],
              ),

            const SizedBox(height: 16),
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                IconButton(
                  icon: const Icon(Icons.edit, size: 20),
                  onPressed: () => _showEditInternshipDialog(context, internship),
                ),
                IconButton(
                  icon: const Icon(Icons.delete, size: 20, color: Colors.red),
                  onPressed: () => _deleteInternship(internship['id']),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _toggleInternshipStatus(String internshipId, bool isActive) async {
    try {
      await supabase
          .from('internship_programs')
          .update({
        'is_active': isActive,
        'updated_at': DateTime.now().toIso8601String()
      })
          .eq('id', internshipId);

      // Refresh the list after update
      _loadInternships();

      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Internship ${isActive ? 'activated' : 'deactivated'}')),
        );
      }
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error updating internship: $e')),
        );
      }
    }
  }

  Future<void> _deleteInternship(String internshipId) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete Internship Program'),
        content: const Text('Are you sure you want to delete this internship program?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Delete', style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      try {
        await supabase.from('internship_programs').delete().eq('id', internshipId);

        // Refresh the list after deletion
        _loadInternships();

        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Internship program deleted successfully')),
          );
        }
      } catch (e) {
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Error deleting internship: $e')),
          );
        }
      }
    }
  }

  void _showEditInternshipDialog(BuildContext context, Map<String, dynamic> internship) {
    showDialog(
      context: context,
      builder: (context) => InternshipEditDialog(internship: internship),
    ).then((_) {
      // Refresh the list when the dialog closes (after save/cancel)
      _loadInternships();
    });
  }
}

// Internship Edit Dialog
class InternshipEditDialog extends StatefulWidget {
  final Map<String, dynamic>? internship;

  const InternshipEditDialog({super.key, this.internship});

  @override
  State<InternshipEditDialog> createState() => _InternshipEditDialogState();
}

class _InternshipEditDialogState extends State<InternshipEditDialog> {
  final _formKey = GlobalKey<FormState>();
  final _titleController = TextEditingController();
  final _descriptionController = TextEditingController();
  final _durationController = TextEditingController();
  final _locationController = TextEditingController();
  final _stipendController = TextEditingController();
  final List<String> _requirements = [];
  final _reqController = TextEditingController();

  @override
  void initState() {
    super.initState();
    if (widget.internship != null) {
      _titleController.text = widget.internship!['title'] ?? '';
      _descriptionController.text = widget.internship!['description'] ?? '';
      _durationController.text = widget.internship!['duration'] ?? '';
      _locationController.text = widget.internship!['location'] ?? '';
      _stipendController.text = widget.internship!['stipend'] ?? '';
      _requirements.addAll(List<String>.from(widget.internship!['requirements'] ?? []));
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(widget.internship == null ? 'Add Internship Program' : 'Edit Internship Program'),
      content: SingleChildScrollView(
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextFormField(
                controller: _titleController,
                decoration: const InputDecoration(labelText: 'Internship Title'),
                validator: (value) => value?.isEmpty == true ? 'Required' : null,
              ),
              TextFormField(
                controller: _durationController,
                decoration: const InputDecoration(labelText: 'Duration (e.g., 3-6 months)'),
                validator: (value) => value?.isEmpty == true ? 'Required' : null,
              ),
              TextFormField(
                controller: _locationController,
                decoration: const InputDecoration(labelText: 'Location'),
              ),
              TextFormField(
                controller: _stipendController,
                decoration: const InputDecoration(labelText: 'Stipend (optional)'),
              ),
              TextFormField(
                controller: _descriptionController,
                decoration: const InputDecoration(labelText: 'Description'),
                maxLines: 4,
                validator: (value) => value?.isEmpty == true ? 'Required' : null,
              ),
              const SizedBox(height: 16),
              _buildRequirementsSection(),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        ElevatedButton(
          onPressed: _saveInternship,
          child: const Text('Save'),
        ),
      ],
    );
  }

  Widget _buildRequirementsSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Requirements',
          style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            Expanded(
              child: TextFormField(
                controller: _reqController,
                decoration: const InputDecoration(
                  hintText: 'Add requirement',
                  border: OutlineInputBorder(),
                  contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                ),
                onFieldSubmitted: (value) {
                  if (value.trim().isNotEmpty) {
                    _addRequirement();
                  }
                },
              ),
            ),
            const SizedBox(width: 8),
            IconButton(
              icon: const Icon(Icons.add),
              onPressed: _addRequirement,
            ),
          ],
        ),
        const SizedBox(height: 8),
        ..._requirements.asMap().entries.map((entry) {
          final index = entry.key;
          final item = entry.value;
          return Card(
            margin: const EdgeInsets.only(bottom: 4),
            child: ListTile(
              dense: true,
              contentPadding: const EdgeInsets.symmetric(horizontal: 12),
              title: Text(item),
              trailing: IconButton(
                icon: const Icon(Icons.remove, size: 16),
                onPressed: () => _removeRequirement(index),
              ),
            ),
          );
        }),

        if (_requirements.isEmpty)
          const Padding(
            padding: EdgeInsets.only(top: 8.0),
            child: Text(
              'No requirements added yet',
              style: TextStyle(color: Colors.grey, fontStyle: FontStyle.italic),
            ),
          ),
      ],
    );
  }

  void _addRequirement() {
    final requirement = _reqController.text.trim();
    if (requirement.isNotEmpty) {
      setState(() {
        _requirements.add(requirement);
        _reqController.clear();
      });
    }
  }

  void _removeRequirement(int index) {
    setState(() {
      _requirements.removeAt(index);
    });
  }

  Future<void> _saveInternship() async {
    if (_formKey.currentState!.validate()) {
      try {
        final internshipData = {
          'title': _titleController.text,
          'description': _descriptionController.text,
          'duration': _durationController.text,
          'location': _locationController.text.isNotEmpty ? _locationController.text : null,
          'stipend': _stipendController.text.isNotEmpty ? _stipendController.text : null,
          'requirements': _requirements,
          'updated_at': DateTime.now().toIso8601String(),
        };

        if (widget.internship == null) {
          await supabase.from('internship_programs').insert(internshipData);
        } else {
          await supabase
              .from('internship_programs')
              .update(internshipData)
              .eq('id', widget.internship!['id']);
        }

        if (context.mounted) {
          Navigator.pop(context);
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Internship ${widget.internship == null ? 'added' : 'updated'} successfully'),
            ),
          );
        }
      } catch (e) {
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Error saving internship: $e')),
          );
        }
      }
    }
  }

  @override
  void dispose() {
    _titleController.dispose();
    _descriptionController.dispose();
    _durationController.dispose();
    _locationController.dispose();
    _stipendController.dispose();
    _reqController.dispose();
    super.dispose();
  }
}

// Careers Content Management
class CareersContentManagement extends StatefulWidget {
  const CareersContentManagement({super.key});

  @override
  State<CareersContentManagement> createState() => _CareersContentManagementState();
}

class _CareersContentManagementState extends State<CareersContentManagement> {
  @override
  Widget build(BuildContext context) {
    return StreamBuilder<List<Map<String, dynamic>>>(
      stream: supabase
          .from('careers_content')
          .stream(primaryKey: ['id'])
          .order('section', ascending: true)
          .map((list) => list.cast<Map<String, dynamic>>()),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }

        if (snapshot.hasError) {
          return Center(child: Text('Error: ${snapshot.error}'));
        }

        final contentItems = snapshot.data ?? [];

        return ListView.builder(
          padding: const EdgeInsets.all(16),
          itemCount: contentItems.length,
          itemBuilder: (context, index) {
            final content = contentItems[index];
            return _buildContentCard(content);
          },
        );
      },
    );
  }

  Widget _buildContentCard(Map<String, dynamic> content) {
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              content['section'] ?? 'No Section',
              style: const TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: Colors.blue,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              content['title'] ?? 'No Title',
              style: const TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w500,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              content['content'] ?? 'No Content',
              maxLines: 3,
              overflow: TextOverflow.ellipsis,
            ),
            const SizedBox(height: 12),
            Align(
              alignment: Alignment.centerRight,
              child: ElevatedButton(
                onPressed: () => _editContent(content),
                child: const Text('Edit Content'),
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _editContent(Map<String, dynamic> content) {
    showDialog(
      context: context,
      builder: (context) => ContentEditDialog(content: content),
    );
  }
}

// Content Edit Dialog
class ContentEditDialog extends StatefulWidget {
  final Map<String, dynamic> content;

  const ContentEditDialog({super.key, required this.content});

  @override
  State<ContentEditDialog> createState() => _ContentEditDialogState();
}

class _ContentEditDialogState extends State<ContentEditDialog> {
  final _formKey = GlobalKey<FormState>();
  final _titleController = TextEditingController();
  final _contentController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _titleController.text = widget.content['title'] ?? '';
    _contentController.text = widget.content['content'] ?? '';
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text('Edit ${widget.content['section']}'),
      content: SingleChildScrollView(
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextFormField(
                controller: _titleController,
                decoration: const InputDecoration(labelText: 'Title'),
                validator: (value) => value?.isEmpty == true ? 'Required' : null,
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _contentController,
                decoration: const InputDecoration(labelText: 'Content'),
                maxLines: 5,
                validator: (value) => value?.isEmpty == true ? 'Required' : null,
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        ElevatedButton(
          onPressed: _saveContent,
          child: const Text('Save'),
        ),
      ],
    );
  }

  Future<void> _saveContent() async {
    if (_formKey.currentState!.validate()) {
      try {
        await supabase
            .from('careers_content')
            .update({
          'title': _titleController.text,
          'content': _contentController.text,
          'updated_at': DateTime.now().toIso8601String(),
        })
            .eq('id', widget.content['id']);

        if (context.mounted) {
          Navigator.pop(context);
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Content updated successfully')),
          );
        }
      } catch (e) {
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Error updating content: $e')),
          );
        }
      }
    }
  }

  @override
  void dispose() {
    _titleController.dispose();
    _contentController.dispose();
    super.dispose();
  }
}

// Account Details Edit Dialog
class AccountDetailsEditDialog extends StatefulWidget {
  const AccountDetailsEditDialog({super.key});

  @override
  State<AccountDetailsEditDialog> createState() => _AccountDetailsEditDialogState();
}

class _AccountDetailsEditDialogState extends State<AccountDetailsEditDialog> {
  final _formKey = GlobalKey<FormState>();
  final _bankNameController = TextEditingController();
  final _accountNumberController = TextEditingController();
  final _accountNameController = TextEditingController();
  final _additionalInfoController = TextEditingController();

  bool _isLoading = false;
  bool _isEditing = false;

  @override
  void initState() {
    super.initState();
    _loadAccountDetails();
  }

  Future<void> _loadAccountDetails() async {
    setState(() {
      _isLoading = true;
    });

    try {
      // Try to load existing account details
      final response = await supabase
          .from('account_details')
          .select('*')
          .maybeSingle(); // Use maybeSingle instead of single with onError

      if (response != null) {
        _bankNameController.text = response['bank_name'] ?? '';
        _accountNumberController.text = response['account_number'] ?? '';
        _accountNameController.text = response['account_name'] ?? '';
        _additionalInfoController.text = response['additional_info'] ?? '';
      }
    } catch (e) {
      debugPrint('Error loading account details: $e');
    } finally {
      setState(() {
        _isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Edit Account Details'),
      content: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : SingleChildScrollView(
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextFormField(
                controller: _bankNameController,
                decoration: const InputDecoration(
                  labelText: 'Bank Name',
                  hintText: 'e.g., Jaiz Bank',
                ),
                validator: (value) => value?.isEmpty == true ? 'Required' : null,
                readOnly: !_isEditing,
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _accountNumberController,
                decoration: const InputDecoration(
                  labelText: 'Account Number',
                  hintText: 'e.g., 1234 5678 9012 3456',
                ),
                validator: (value) => value?.isEmpty == true ? 'Required' : null,
                readOnly: !_isEditing,
                keyboardType: TextInputType.number,
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _accountNameController,
                decoration: const InputDecoration(
                  labelText: 'Account Name',
                  hintText: 'e.g., Houserite Ltd',
                ),
                validator: (value) => value?.isEmpty == true ? 'Required' : null,
                readOnly: !_isEditing,
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _additionalInfoController,
                decoration: const InputDecoration(
                  labelText: 'Additional Information (Optional)',
                  hintText: 'Any additional payment instructions...',
                ),
                maxLines: 3,
                readOnly: !_isEditing,
              ),
              const SizedBox(height: 16),
              if (!_isEditing)
                ElevatedButton(
                  onPressed: () {
                    setState(() {
                      _isEditing = true;
                    });
                  },
                  child: const Text('Edit Details'),
                ),
            ],
          ),
        ),
      ),
      actions: _buildActions(),
    );
  }

  List<Widget> _buildActions() {
    if (_isEditing) {
      return [
        TextButton(
          onPressed: () {
            setState(() {
              _isEditing = false;
            });
            _loadAccountDetails(); // Reload original data
          },
          child: const Text('Cancel'),
        ),
        ElevatedButton(
          onPressed: _saveAccountDetails,
          child: const Text('Save'),
        ),
      ];
    } else {
      return [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Close'),
        ),
      ];
    }
  }

  Future<void> _saveAccountDetails() async {
    if (_formKey.currentState!.validate()) {
      try {
        final accountData = {
          'bank_name': _bankNameController.text,
          'account_number': _accountNumberController.text,
          'account_name': _accountNameController.text,
          'additional_info': _additionalInfoController.text.isEmpty ? null : _additionalInfoController.text,
          'updated_at': DateTime.now().toIso8601String(),
        };

        // Check if account details already exist
        final existing = await supabase
            .from('account_details')
            .select('id')
            .maybeSingle(); // Use maybeSingle

        if (existing != null) {
          // Update existing
          await supabase
              .from('account_details')
              .update(accountData)
              .eq('id', existing['id']);
        } else {
          // Insert new
          await supabase.from('account_details').insert(accountData);
        }

        if (context.mounted) {
          setState(() {
            _isEditing = false;
          });
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Account details saved successfully')),
          );
        }
      } catch (e) {
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Error saving account details: $e')),
          );
        }
      }
    }
  }

  @override
  void dispose() {
    _bankNameController.dispose();
    _accountNumberController.dispose();
    _accountNameController.dispose();
    _additionalInfoController.dispose();
    super.dispose();
  }
}