import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'dart:convert';
import 'package:intl/intl.dart';

class AdminBlogManagementPage extends StatefulWidget {
  const AdminBlogManagementPage({super.key});

  @override
  State<AdminBlogManagementPage> createState() => _AdminBlogManagementPageState();
}

class _AdminBlogManagementPageState extends State<AdminBlogManagementPage> {
  final String apiBaseUrl = 'https://houseapp-871194659701.europe-west1.run.app/api/v1';
  final _secureStorage = const FlutterSecureStorage();
  
  List<dynamic> blogs = [];
  bool isLoading = true;
  String? errorMessage;
  String? _token;

  @override
  void initState() {
    super.initState();
    _loadTokenAndFetchBlogs();
  }

  Future<void> _loadTokenAndFetchBlogs() async {
    _token = await _secureStorage.read(key: 'auth_token');
    _fetchBlogs();
  }

  Future<void> _fetchBlogs() async {
    try {
      setState(() {
        isLoading = true;
        errorMessage = null;
      });

      if (_token == null) {
        throw Exception('No authentication token found');
      }

      final response = await http.get(
        Uri.parse('$apiBaseUrl/admin/blogs?limit=100'),
        headers: {
          'Authorization': 'Bearer $_token',
          'Content-Type': 'application/json',
        },
      );

      if (response.statusCode == 200) {
        setState(() {
          blogs = jsonDecode(response.body);
          isLoading = false;
        });
      } else {
        throw Exception('Failed to fetch blogs');
      }
    } catch (e) {
      setState(() {
        errorMessage = 'Error: ${e.toString()}';
        isLoading = false;
      });
    }
  }

  void _showAddBlogDialog() {
    final titleController = TextEditingController();
    final descriptionController = TextEditingController();
    final contentController = TextEditingController();
    final imageController = TextEditingController();
    String selectedCategory = 'buying';

    _showBlogFormDialog(
      title: 'Add New Blog Post',
      titleController: titleController,
      descriptionController: descriptionController,
      contentController: contentController,
      imageController: imageController,
      selectedCategory: selectedCategory,
      onSubmit: () => _createBlog(
        titleController.text,
        descriptionController.text,
        contentController.text,
        selectedCategory,
        imageController.text,
      ),
    );
  }

  void _showEditBlogDialog(String blogId, Map<String, dynamic> blog) {
    final titleController = TextEditingController(text: blog['title'] ?? '');
    final descriptionController = TextEditingController(text: blog['description'] ?? '');
    final contentController = TextEditingController(text: blog['content'] ?? '');
    final imageController = TextEditingController(text: blog['featured_image'] ?? '');
    String selectedCategory = blog['category'] ?? 'buying';

    _showBlogFormDialog(
      title: 'Edit Blog Post',
      titleController: titleController,
      descriptionController: descriptionController,
      contentController: contentController,
      imageController: imageController,
      selectedCategory: selectedCategory,
      onSubmit: () => _updateBlog(
        blogId,
        titleController.text,
        descriptionController.text,
        contentController.text,
        selectedCategory,
        imageController.text,
      ),
    );
  }

  void _showBlogFormDialog({
    required String title,
    required TextEditingController titleController,
    required TextEditingController descriptionController,
    required TextEditingController contentController,
    required TextEditingController imageController,
    required String selectedCategory,
    required Function onSubmit,
  }) {
    String category = selectedCategory;

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(title),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: titleController,
                decoration: const InputDecoration(
                  labelText: 'Title',
                  border: OutlineInputBorder(),
                ),
                maxLength: 500,
              ),
              const SizedBox(height: 12),
              TextField(
                controller: descriptionController,
                decoration: const InputDecoration(
                  labelText: 'Description',
                  border: OutlineInputBorder(),
                ),
                maxLength: 1000,
                maxLines: 3,
              ),
              const SizedBox(height: 12),
              TextField(
                controller: contentController,
                decoration: const InputDecoration(
                  labelText: 'Content (minimum 50 characters)',
                  border: OutlineInputBorder(),
                  helperText: 'Write detailed content for your blog post',
                ),
                maxLines: 5,
              ),
              const SizedBox(height: 12),
              TextField(
                controller: imageController,
                decoration: const InputDecoration(
                  labelText: 'Image URL (optional)',
                  border: OutlineInputBorder(),
                  helperText: 'Paste the URL of the featured image',
                ),
              ),
              const SizedBox(height: 12),
              StatefulBuilder(
                builder: (context, setState) => DropdownButton<String>(
                  value: category,
                  isExpanded: true,
                  items: const [
                    DropdownMenuItem(value: 'buying', child: Text('Buying Guide')),
                    DropdownMenuItem(value: 'investing', child: Text('Investment Tips')),
                    DropdownMenuItem(value: 'neighborhoods', child: Text('Neighborhoods')),
                  ],
                  onChanged: (value) {
                    setState(() {
                      category = value ?? 'buying';
                    });
                  },
                ),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(context);
              onSubmit();
            },
            child: Text(title.contains('Edit') ? 'Update' : 'Create'),
          ),
        ],
      ),
    );
  }

  Future<void> _createBlog(
    String title,
    String description,
    String content,
    String category,
    String imageUrl,
  ) async {
    try {
      // Validate inputs
      if (title.isEmpty || title.length < 5) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Title must be at least 5 characters')),
        );
        return;
      }
      if (description.isEmpty || description.length < 10) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Description must be at least 10 characters')),
        );
        return;
      }
      if (content.length < 50) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Content must be at least 50 characters')),
        );
        return;
      }

      final blogData = {
        'id': DateTime.now().millisecondsSinceEpoch.toString(),
        'title': title,
        'description': description,
        'content': content,
        'category': category,
        'author': 'Houserite Team',
        'read_time': 5,
        'is_published': true,
        'tags': [],
        'featured_image': imageUrl.isNotEmpty ? imageUrl : null,
      };

      final response = await http.post(
        Uri.parse('$apiBaseUrl/admin/blogs'),
        headers: {
          'Authorization': 'Bearer $_token',
          'Content-Type': 'application/json',
        },
        body: jsonEncode(blogData),
      );

      if (response.statusCode == 201 || response.statusCode == 200) {
        _fetchBlogs();
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Blog post created successfully!')),
          );
        }
      } else {
        final errorBody = jsonDecode(response.body);
        throw Exception('Failed to create blog: ${response.statusCode} - ${errorBody.toString()}');
      }
    } catch (e) {
      debugPrint('Blog creation error: ${e.toString()}');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error: ${e.toString()}')),
        );
      }
    }
  }

  Future<void> _updateBlog(
    String blogId,
    String title,
    String description,
    String content,
    String category,
    String imageUrl,
  ) async {
    try {
      // Validate inputs
      if (title.isEmpty || title.length < 5) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Title must be at least 5 characters')),
        );
        return;
      }
      if (description.isEmpty || description.length < 10) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Description must be at least 10 characters')),
        );
        return;
      }
      if (content.length < 50) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Content must be at least 50 characters')),
        );
        return;
      }

      final blogData = {
        'id': blogId,
        'title': title,
        'description': description,
        'content': content,
        'category': category,
        'author': 'Houserite Team',
        'read_time': 5,
        'is_published': true,
        'tags': [],
        'featured_image': imageUrl.isNotEmpty ? imageUrl : null,
      };

      final response = await http.put(
        Uri.parse('$apiBaseUrl/admin/blogs/$blogId'),
        headers: {
          'Authorization': 'Bearer $_token',
          'Content-Type': 'application/json',
        },
        body: jsonEncode(blogData),
      );

      if (response.statusCode == 200) {
        _fetchBlogs();
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Blog post updated successfully!')),
          );
        }
      } else {
        final errorBody = jsonDecode(response.body);
        throw Exception('Failed to update blog: ${response.statusCode} - ${errorBody.toString()}');
      }
    } catch (e) {
      debugPrint('Blog update error: ${e.toString()}');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error: ${e.toString()}')),
        );
      }
    }
  }

  void _showDeleteBlogDialog(String blogId) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete Blog Post'),
        content: const Text('Are you sure you want to delete this blog post?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () async {
              try {
                final response = await http.delete(
                  Uri.parse('$apiBaseUrl/admin/blogs/$blogId'),
                  headers: {
                    'Authorization': 'Bearer $_token',
                    'Content-Type': 'application/json',
                  },
                );

                if (response.statusCode == 200) {
                  Navigator.pop(context);
                  _fetchBlogs();
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Blog post deleted!')),
                  );
                } else {
                  throw Exception('Failed to delete blog');
                }
              } catch (e) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text('Error: ${e.toString()}')),
                );
              }
            },
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            child: const Text('Delete', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Blog Management'),
        elevation: 0,
      ),
      body: isLoading
          ? const Center(child: CircularProgressIndicator())
          : errorMessage != null
              ? Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(errorMessage!),
                      const SizedBox(height: 16),
                      ElevatedButton(
                        onPressed: _fetchBlogs,
                        child: const Text('Retry'),
                      ),
                    ],
                  ),
                )
              : blogs.isEmpty
                  ? Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const Icon(Icons.article_outlined, size: 64, color: Colors.grey),
                          const SizedBox(height: 16),
                          const Text('No blog posts yet'),
                          const SizedBox(height: 16),
                          ElevatedButton.icon(
                            onPressed: _showAddBlogDialog,
                            icon: const Icon(Icons.add),
                            label: const Text('Add First Blog'),
                          ),
                        ],
                      ),
                    )
                  : ListView(
                      padding: const EdgeInsets.all(16),
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              '${blogs.length} Blog Posts',
                              style: Theme.of(context).textTheme.titleLarge,
                            ),
                            ElevatedButton.icon(
                              onPressed: _showAddBlogDialog,
                              icon: const Icon(Icons.add),
                              label: const Text('Add Post'),
                            ),
                          ],
                        ),
                        const SizedBox(height: 16),
                        ...blogs.map((blog) {
                          final createdDate = DateTime.parse(blog['created_at'] as String);
                          final formattedDate = DateFormat('MMM dd, yyyy').format(createdDate);

                          return Card(
                            margin: const EdgeInsets.only(bottom: 12),
                            child: ListTile(
                              contentPadding: const EdgeInsets.all(16),
                              title: Text(
                                blog['title'] ?? 'Untitled',
                                style: const TextStyle(fontWeight: FontWeight.bold),
                              ),
                              subtitle: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const SizedBox(height: 8),
                                  Text(
                                    blog['description'] ?? '',
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                  const SizedBox(height: 8),
                                  Wrap(
                                    spacing: 8,
                                    children: [
                                      Chip(
                                        label: Text(blog['category'] ?? 'uncategorized'),
                                        backgroundColor: Colors.blue.shade100,
                                      ),
                                      Chip(
                                        label: Text('$formattedDate'),
                                        backgroundColor: Colors.grey.shade200,
                                      ),
                                      Chip(
                                        label: Text('Views: ${blog['views_count'] ?? 0}'),
                                        backgroundColor: Colors.green.shade100,
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                              trailing: PopupMenuButton(
                                itemBuilder: (context) => [
                                  PopupMenuItem(
                                    child: const Text('Edit'),
                                    onTap: () => _showEditBlogDialog(blog['id'], blog),
                                  ),
                                  PopupMenuItem(
                                    child: const Text('Delete', style: TextStyle(color: Colors.red)),
                                    onTap: () => _showDeleteBlogDialog(blog['id']),
                                  ),
                                ],
                              ),
                            ),
                          );
                        }).toList(),
                      ],
                    ),
      floatingActionButton: !isLoading && blogs.isNotEmpty
          ? FloatingActionButton.extended(
              onPressed: _showAddBlogDialog,
              icon: const Icon(Icons.add),
              label: const Text('New Post'),
            )
          : null,
    );
  }
}
