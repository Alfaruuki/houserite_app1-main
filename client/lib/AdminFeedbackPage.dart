import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:houseriteapp/Service/api_service.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';

class AdminFeedbackPage extends StatefulWidget {
  const AdminFeedbackPage({super.key});

  @override
  State<AdminFeedbackPage> createState() => _AdminFeedbackPageState();
}

class _AdminFeedbackPageState extends State<AdminFeedbackPage> {
  final _secureStorage = const FlutterSecureStorage();
  String? _token;
  List<Map<String, dynamic>> _feedbackList = [];
  bool _isLoading = true;
  String _filterType = 'all'; // all, high, medium, low
  double _averageRating = 0.0;
  int _totalFeedback = 0;

  static const String apiUrl = 'https://houseapp-871194659701.europe-west1.run.app/api/v1';

  @override
  void initState() {
    super.initState();
    _loadToken();
  }

  Future<void> _loadToken() async {
    _token = await _secureStorage.read(key: 'auth_token');
    if (_token != null && mounted) {
      await _loadFeedback();
    }
  }

  Future<void> _loadFeedback() async {
    if (_token == null) return;

    setState(() => _isLoading = true);
    try {
      final response = await http.get(
        Uri.parse('$apiUrl/admin/feedback?limit=100'),
        headers: {'Authorization': 'Bearer $_token'},
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body) as List;
        
        // Calculate average rating
        double totalRating = 0;
        for (var item in data) {
          totalRating += (item['rating'] ?? 0);
        }
        double avgRating = data.isNotEmpty ? totalRating / data.length : 0.0;

        if (mounted) {
          setState(() {
            _feedbackList = data.cast<Map<String, dynamic>>();
            _totalFeedback = data.length;
            _averageRating = avgRating;
            _isLoading = false;
          });
        }
      } else if (response.statusCode == 401) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Unauthorized. Please login again.')),
          );
          setState(() => _isLoading = false);
        }
      } else {
        throw Exception('Failed to load feedback: ${response.statusCode}');
      }
    } catch (e) {
      debugPrint('Error loading feedback: $e');
      if (mounted) {
        setState(() => _isLoading = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error loading feedback: $e')),
        );
      }
    }
  }

  void _showRequestFeedbackDialog() {
    showDialog(
      context: context,
      builder: (context) => const RequestFeedbackDialog(),
    ).then((result) {
      if (result == true) {
        // Refresh feedback list after sending request
        _loadFeedback();
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Feedback & Service Ratings'),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: _loadFeedback,
            tooltip: 'Refresh feedback',
          ),
          IconButton(
            icon: const Icon(Icons.mail),
            onPressed: _showRequestFeedbackDialog,
            tooltip: 'Request feedback from users',
          ),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : SingleChildScrollView(
              child: Column(
                children: [
                  // Summary Cards
                  Padding(
                    padding: const EdgeInsets.all(16.0),
                    child: Row(
                      children: [
                        Expanded(
                          child: _buildSummaryCard(
                            title: 'Total Feedback',
                            value: _totalFeedback.toString(),
                            icon: Icons.feedback,
                            color: Colors.blue,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: _buildSummaryCard(
                            title: 'Average Rating',
                            value: _averageRating.toStringAsFixed(1),
                            icon: Icons.star,
                            color: Colors.amber,
                          ),
                        ),
                      ],
                    ),
                  ),

                  // Filter Chips
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16.0),
                    child: Wrap(
                      spacing: 8,
                      children: [
                        FilterChip(
                          selected: _filterType == 'all',
                          label: const Text('All Feedback'),
                          onSelected: (selected) {
                            setState(() => _filterType = 'all');
                          },
                        ),
                        FilterChip(
                          selected: _filterType == 'high',
                          label: const Text('High Rating (4-5 ⭐)'),
                          onSelected: (selected) {
                            setState(() => _filterType = 'high');
                          },
                        ),
                        FilterChip(
                          selected: _filterType == 'medium',
                          label: const Text('Medium Rating (2-3 ⭐)'),
                          onSelected: (selected) {
                            setState(() => _filterType = 'medium');
                          },
                        ),
                        FilterChip(
                          selected: _filterType == 'low',
                          label: const Text('Low Rating (1 ⭐)'),
                          onSelected: (selected) {
                            setState(() => _filterType = 'low');
                          },
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 16),

                  // Feedback List
                  _feedbackList.isEmpty
                      ? Padding(
                          padding: const EdgeInsets.all(32.0),
                          child: Column(
                            children: [
                              Icon(
                                Icons.feedback_outlined,
                                size: 64,
                                color: Colors.grey[400],
                              ),
                              const SizedBox(height: 16),
                              Text(
                                'No feedback available yet',
                                style: TextStyle(
                                  fontSize: 16,
                                  color: Colors.grey[600],
                                ),
                              ),
                            ],
                          ),
                        )
                      : ListView.builder(
                          shrinkWrap: true,
                          physics: const NeverScrollableScrollPhysics(),
                          itemCount: _feedbackList.length,
                          itemBuilder: (context, index) {
                            final feedback = _feedbackList[index];
                            return _buildFeedbackCard(feedback);
                          },
                        ),
                ],
              ),
            ),
    );
  }

  Widget _buildSummaryCard({
    required String title,
    required String value,
    required IconData icon,
    required Color color,
  }) {
    return Card(
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          children: [
            Icon(icon, size: 32, color: color),
            const SizedBox(height: 8),
            Text(
              value,
              style: const TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              title,
              style: TextStyle(
                fontSize: 12,
                color: Colors.grey[600],
              ),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildFeedbackCard(Map<String, dynamic> feedback) {
    final rating = feedback['rating'] ?? 0;
    final title = feedback['title'] ?? 'Feedback';
    final description = feedback['description'] ?? '';
    final submittedBy = feedback['submitted_by'] ?? 'Anonymous';
    final createdAt = feedback['created_at'] ?? '';
    final status = feedback['status'] ?? 'new'; // new, reviewed, resolved
    final feedbackId = feedback['id'];

    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: InkWell(
        onTap: () => _showFeedbackDetail(feedback),
        child: Padding(
          padding: const EdgeInsets.all(16.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Header with rating and status
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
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
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        const SizedBox(height: 4),
                        Row(
                          children: [
                            ..._buildStarRating(rating),
                            const SizedBox(width: 8),
                            Text(
                              '$rating.0',
                              style: TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w500,
                                color: _getRatingColor(rating),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  _buildStatusChip(status),
                ],
              ),
              const SizedBox(height: 12),

              // Description
              if (description.isNotEmpty)
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      description,
                      style: TextStyle(
                        fontSize: 13,
                        color: Colors.grey[700],
                      ),
                      maxLines: 3,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 12),
                  ],
                ),

              // Footer with metadata
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'By: $submittedBy',
                        style: TextStyle(
                          fontSize: 12,
                          color: Colors.grey[600],
                        ),
                      ),
                      if (createdAt.isNotEmpty)
                        Text(
                          createdAt,
                          style: TextStyle(
                            fontSize: 12,
                            color: Colors.grey[600],
                          ),
                        ),
                    ],
                  ),
                  PopupMenuButton(
                    itemBuilder: (context) => [
                      const PopupMenuItem(
                        value: 'view',
                        child: Text('View Details'),
                      ),
                      const PopupMenuItem(
                        value: 'mark_reviewed',
                        child: Text('Mark as Reviewed'),
                      ),
                      const PopupMenuItem(
                        value: 'resolve',
                        child: Text('Mark as Resolved'),
                      ),
                      const PopupMenuItem(
                        value: 'delete',
                        child: Text('Delete'),
                      ),
                    ],
                    onSelected: (value) {
                      _handleFeedbackAction(value, feedback);
                    },
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  List<Widget> _buildStarRating(int rating) {
    return List.generate(
      5,
      (index) => Icon(
        index < rating ? Icons.star : Icons.star_outline,
        size: 16,
        color: Colors.amber,
      ),
    );
  }

  Color _getRatingColor(int rating) {
    if (rating >= 4) return Colors.green;
    if (rating >= 2) return Colors.orange;
    return Colors.red;
  }

  Widget _buildStatusChip(String status) {
    Color color;
    String label;

    switch (status) {
      case 'reviewed':
        color = Colors.blue;
        label = 'Reviewed';
        break;
      case 'resolved':
        color = Colors.green;
        label = 'Resolved';
        break;
      default:
        color = Colors.grey;
        label = 'New';
    }

    return Chip(
      label: Text(
        label,
        style: const TextStyle(color: Colors.white, fontSize: 12),
      ),
      backgroundColor: color,
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
    );
  }

  void _handleFeedbackAction(String action, Map<String, dynamic> feedback) {
    switch (action) {
      case 'view':
        _showFeedbackDetail(feedback);
        break;
      case 'mark_reviewed':
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Marked as reviewed')),
        );
        // TODO: Implement API call to update status
        break;
      case 'resolve':
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Marked as resolved')),
        );
        // TODO: Implement API call to update status
        break;
      case 'delete':
        _confirmDelete(feedback);
        break;
    }
  }

  void _showFeedbackDetail(Map<String, dynamic> feedback) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(feedback['title'] ?? 'Feedback Details'),
        content: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                'Rating: ${feedback['rating']} ⭐',
                style: const TextStyle(fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 12),
              Text(
                'Submitted by: ${feedback['submitted_by'] ?? 'Anonymous'}',
                style: TextStyle(color: Colors.grey[600], fontSize: 12),
              ),
              const SizedBox(height: 12),
              Text(
                feedback['description'] ?? 'No description provided',
                style: const TextStyle(fontSize: 14),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }

  void _confirmDelete(Map<String, dynamic> feedback) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete Feedback'),
        content: const Text('Are you sure you want to delete this feedback?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () {
              Navigator.pop(context);
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('Feedback deleted')),
              );
              // TODO: Implement API call to delete
            },
            child: const Text('Delete', style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );
  }
}
// Request Feedback Dialog Widget
class RequestFeedbackDialog extends StatefulWidget {
  const RequestFeedbackDialog({super.key});

  @override
  State<RequestFeedbackDialog> createState() => _RequestFeedbackDialogState();
}

class _RequestFeedbackDialogState extends State<RequestFeedbackDialog> {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  final _subjectController = TextEditingController();
  final _messageController = TextEditingController();
  
  String _recipientType = 'all'; // all, users, properties
  bool _isSending = false;

  static const String apiUrl = 'https://houseapp-871194659701.europe-west1.run.app/api/v1';

  @override
  void dispose() {
    _emailController.dispose();
    _subjectController.dispose();
    _messageController.dispose();
    super.dispose();
  }

  Future<void> _sendFeedbackRequest() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isSending = true);

    try {
      // Get auth token
      final token = await FlutterSecureStorage().read(key: 'auth_token');
      
      if (token == null) {
        throw Exception('User not authenticated');
      }

      final response = await http.post(
        Uri.parse('$apiUrl/admin/feedback/request'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $token',
        },
        body: jsonEncode({
          'recipient_type': _recipientType,
          'recipient_email': _emailController.text.isNotEmpty ? _emailController.text : null,
          'subject': _subjectController.text,
          'message': _messageController.text,
        }),
      );

      if (response.statusCode == 200) {
        if (mounted) {
          setState(() => _isSending = false);
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Feedback request sent successfully! Check logs if email not received.'),
              duration: Duration(seconds: 4),
            ),
          );
          Navigator.pop(context, true);
        }
      } else {
        final errorData = jsonDecode(response.body);
        throw Exception(errorData['detail'] ?? 'Failed to send feedback request');
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isSending = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error: $e')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: SingleChildScrollView(
        child: Padding(
          padding: const EdgeInsets.all(24.0),
          child: Form(
            key: _formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Header
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      'Request User Feedback',
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    IconButton(
                      icon: const Icon(Icons.close),
                      onPressed: () => Navigator.pop(context),
                    ),
                  ],
                ),
                const SizedBox(height: 16),

                // Description
                Text(
                  'Send a feedback form to collect user ratings and comments',
                  style: TextStyle(
                    fontSize: 14,
                    color: Colors.grey[600],
                  ),
                ),
                const SizedBox(height: 24),

                // Recipient Type Section
                Text(
                  'Send To',
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: Colors.grey[800],
                  ),
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  children: [
                    ChoiceChip(
                      label: const Text('All Users'),
                      selected: _recipientType == 'all',
                      onSelected: (selected) {
                        if (selected) {
                          setState(() => _recipientType = 'all');
                          _emailController.clear();
                        }
                      },
                    ),
                    ChoiceChip(
                      label: const Text('Specific User'),
                      selected: _recipientType == 'users',
                      onSelected: (selected) {
                        if (selected) {
                          setState(() => _recipientType = 'users');
                        }
                      },
                    ),
                    ChoiceChip(
                      label: const Text('Property Owners'),
                      selected: _recipientType == 'properties',
                      onSelected: (selected) {
                        if (selected) {
                          setState(() => _recipientType = 'properties');
                          _emailController.clear();
                        }
                      },
                    ),
                  ],
                ),
                const SizedBox(height: 24),

                // Email field (only for specific user)
                if (_recipientType == 'users')
                  Column(
                    children: [
                      TextFormField(
                        controller: _emailController,
                        decoration: InputDecoration(
                          labelText: 'User Email Address',
                          prefixIcon: const Icon(Icons.email),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(8),
                          ),
                        ),
                        validator: (value) {
                          if (value == null || value.isEmpty) {
                            return 'Email is required';
                          }
                          if (!RegExp(r'^[^@]+@[^@]+\.[^@]+$').hasMatch(value)) {
                            return 'Enter a valid email';
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: 16),
                    ],
                  ),

                // Subject field
                TextFormField(
                  controller: _subjectController,
                  decoration: InputDecoration(
                    labelText: 'Email Subject',
                    prefixIcon: const Icon(Icons.subject),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                    hintText: 'e.g., We\'d love your feedback!',
                  ),
                  validator: (value) {
                    if (value == null || value.isEmpty) {
                      return 'Subject is required';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 16),

                // Message field
                TextFormField(
                  controller: _messageController,
                  maxLines: 5,
                  decoration: InputDecoration(
                    labelText: 'Email Message',
                    prefixIcon: const Icon(Icons.message),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                    hintText: 'Write a personalized message to include in the email...',
                  ),
                  validator: (value) {
                    if (value == null || value.isEmpty) {
                      return 'Message is required';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 16),

                // Form Fields Info
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.blue.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: Colors.blue.withOpacity(0.3)),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Form Fields to Collect:',
                        style: TextStyle(
                          fontWeight: FontWeight.w600,
                          fontSize: 13,
                        ),
                      ),
                      const SizedBox(height: 8),
                      ...[
                        '⭐ Star Rating (1-5)',
                        '💬 Feedback/Comments',
                        '👤 Full Name',
                        '📍 State',
                        '🌍 Country',
                      ].map((field) => Padding(
                            padding: const EdgeInsets.only(bottom: 4),
                            child: Text(
                              field,
                              style: TextStyle(
                                fontSize: 12,
                                color: Colors.grey[700],
                              ),
                            ),
                          )),
                    ],
                  ),
                ),
                const SizedBox(height: 24),

                // Action Buttons
                Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    TextButton(
                      onPressed: _isSending ? null : () => Navigator.pop(context),
                      child: const Text('Cancel'),
                    ),
                    const SizedBox(width: 12),
                    ElevatedButton.icon(
                      onPressed: _isSending ? null : _sendFeedbackRequest,
                      icon: _isSending
                          ? const SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : const Icon(Icons.send),
                      label: Text(_isSending ? 'Sending...' : 'Send Request'),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}