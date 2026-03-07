import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:image_picker/image_picker.dart';
import 'dart:convert';
import 'dart:typed_data';
import 'package:intl/intl.dart';

class AdminBlogManagementPage extends StatefulWidget {
  const AdminBlogManagementPage({super.key});

  @override
  State<AdminBlogManagementPage> createState() => _AdminBlogManagementPageState();
}

class _AdminBlogManagementPageState extends State<AdminBlogManagementPage> {
  final String apiBaseUrl = 'https://houseriteapp-main-backend-production.up.railway.app/api/v1';
  final _secureStorage = const FlutterSecureStorage();
  final _imagePicker = ImagePicker();
  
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
    String selectedCategory = 'buying';
    XFile? selectedImage;

    _showBlogFormDialog(
      title: 'Add New Blog Post',
      titleController: titleController,
      descriptionController: descriptionController,
      contentController: contentController,
      selectedCategory: selectedCategory,
      selectedImage: selectedImage,
      onSubmit: () => _createBlog(
        titleController.text,
        descriptionController.text,
        contentController.text,
        selectedCategory,
        selectedImage,
      ),
      onImageSelected: (image) {
        selectedImage = image;
      },
    );
  }

  void _showEditBlogDialog(String blogId, Map<String, dynamic> blog) {
    final titleController = TextEditingController(text: blog['title'] ?? '');
    final descriptionController = TextEditingController(text: blog['description'] ?? '');
    final contentController = TextEditingController(text: blog['content'] ?? '');
    String selectedCategory = blog['category'] ?? 'buying';
    XFile? selectedImage;

    _showBlogFormDialog(
      title: 'Edit Blog Post',
      titleController: titleController,
      descriptionController: descriptionController,
      contentController: contentController,
      selectedCategory: selectedCategory,
      selectedImage: selectedImage,
      existingImageUrl: blog['featured_image'],
      onSubmit: () => _updateBlog(
        blogId,
        titleController.text,
        descriptionController.text,
        contentController.text,
        selectedCategory,
        selectedImage,
      ),
      onImageSelected: (image) {
        selectedImage = image;
      },
    );
  }

  void _showBlogFormDialog({
    required String title,
    required TextEditingController titleController,
    required TextEditingController descriptionController,
    required TextEditingController contentController,
    required String selectedCategory,
    required XFile? selectedImage,
    required Function onSubmit,
    required Function(XFile?) onImageSelected,
    String? existingImageUrl,
  }) {
    String category = selectedCategory;
    XFile? currentImage = selectedImage;

    showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setState) => AlertDialog(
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
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    border: Border.all(color: Colors.grey),
                    borderRadius: BorderRadius.circular(4),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('Featured Image:',
                          style: TextStyle(fontWeight: FontWeight.bold)),
                      const SizedBox(height: 8),
                      if (currentImage != null)
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            if (!kIsWeb)
                              FutureBuilder<Uint8List>(
                                future: currentImage!.readAsBytes(),
                                builder: (context, snapshot) {
                                  if (snapshot.hasData) {
                                    return Image.memory(
                                      snapshot.data!,
                                      height: 150,
                                      width: double.infinity,
                                      fit: BoxFit.cover,
                                    );
                                  }
                                  return Container(
                                    height: 150,
                                    width: double.infinity,
                                    color: Colors.grey[300],
                                    child: const Center(
                                      child: CircularProgressIndicator(),
                                    ),
                                  );
                                },
                              ),
                            if (kIsWeb)
                              Container(
                                padding: const EdgeInsets.all(12),
                                decoration: BoxDecoration(
                                  color: Colors.green[50],
                                  border: Border.all(color: Colors.green),
                                  borderRadius: BorderRadius.circular(4),
                                ),
                                child: Text(
                                  '✓ Image selected: ${currentImage!.name}',
                                  style: const TextStyle(
                                    color: Colors.green,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ),
                            const SizedBox(height: 8),
                            ElevatedButton(
                              onPressed: () {
                                setState(() {
                                  currentImage = null;
                                });
                                onImageSelected(null);
                              },
                              style: ElevatedButton.styleFrom(
                                backgroundColor: Colors.red,
                              ),
                              child: const Text('Remove Image',
                                  style: TextStyle(color: Colors.white)),
                            ),
                          ],
                        )
                      else if (existingImageUrl != null && existingImageUrl.isNotEmpty)
                        Column(
                          children: [
                            Text('Current: $existingImageUrl',
                                style: const TextStyle(fontSize: 12, color: Colors.grey)),
                            const SizedBox(height: 8),
                          ],
                        ),
                      ElevatedButton.icon(
                        onPressed: () async {
                          final XFile? image = await _imagePicker.pickImage(
                            source: ImageSource.gallery,
                            maxWidth: 1920,
                            maxHeight: 1080,
                          );
                          if (image != null) {
                            setState(() {
                              currentImage = image;
                            });
                            onImageSelected(image);
                          }
                        },
                        icon: const Icon(Icons.image),
                        label: const Text('Pick Image'),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                DropdownButton<String>(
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
      ),
    );
  }

  Future<void> _createBlog(
    String title,
    String description,
    String content,
    String category,
    XFile? imageFile,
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

      String? imageUrl;
      if (imageFile != null) {
        imageUrl = await _convertImageToBase64(imageFile);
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
        'featured_image': imageUrl,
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
    XFile? imageFile,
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

      String? imageUrl;
      if (imageFile != null) {
        imageUrl = await _convertImageToBase64(imageFile);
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
        'featured_image': imageUrl,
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

  Future<String?> _convertImageToBase64(XFile imageFile) async {
    try {
      debugPrint('🖼️ Starting image conversion...');
      debugPrint('📁 Image path: ${imageFile.path}');
      debugPrint('📝 Image name: ${imageFile.name}');
      debugPrint('📊 Image MIME type: ${imageFile.mimeType}');
      
      // Read the file bytes
      Uint8List bytes;
      try {
        bytes = await imageFile.readAsBytes();
      } catch (e) {
        debugPrint('❌ Failed to read file bytes: $e');
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Unable to read image file. Please try another image.'),
            ),
          );
        }
        return null;
      }
      
      debugPrint('📦 Original image size: ${(bytes.length / 1024).toStringAsFixed(2)} KB');
      
      // Check image size (max 300KB uncompressed)
      if (bytes.length > 300000) {
        debugPrint('⚠️ Image too large (${(bytes.length / 1024 / 1024).toStringAsFixed(2)} MB)');
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Image too large (max 300KB). Please compress and try again.'),
              duration: Duration(seconds: 3),
            ),
          );
        }
        return null;
      }
      
      // Convert to base64
      String base64String;
      try {
        base64String = base64Encode(bytes);
        debugPrint('✅ Base64 encoded successfully');
        debugPrint('📐 Base64 string size: ${(base64String.length / 1024).toStringAsFixed(2)} KB');
      } catch (e) {
        debugPrint('❌ Failed to encode to base64: $e');
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Failed to encode image: $e')),
          );
        }
        return null;
      }
      
      // Determine MIME type
      String mimeType = imageFile.mimeType ?? 'image/jpeg';
      if (!mimeType.startsWith('image/')) {
        mimeType = 'image/jpeg';
      }
      
      final dataUri = 'data:$mimeType;base64,$base64String';
      debugPrint('✅ Image converted to data URI successfully');
      
      return dataUri;
    } catch (e) {
      debugPrint('❌ Unexpected error during image conversion: ${e.toString()}');
      debugPrint('Stack trace: ${StackTrace.current}');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error: ${e.toString()}'),
            duration: const Duration(seconds: 3),
          ),
        );
      }
      return null;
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
