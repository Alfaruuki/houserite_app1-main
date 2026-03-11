import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'dart:async';
import 'package:http/http.dart' as http;
import 'dart:convert';

class ContactSupportPage extends StatefulWidget {
  final String propertyTitle;
  final String propertyPrice;
  final String propertyLocation;
  final String propertyId;
  final String? conversationId;

  const ContactSupportPage({
    super.key,
    required this.propertyTitle,
    required this.propertyPrice,
    required this.propertyLocation,
    required this.propertyId,
    this.conversationId,
  });

  @override
  State<ContactSupportPage> createState() => _ContactSupportPageState();
}

class _ContactSupportPageState extends State<ContactSupportPage> {
  final TextEditingController _messageController = TextEditingController();
  final List<Map<String, dynamic>> _messages = [];
  bool _isSending = false;
  bool _isLoading = true;
  String? _conversationId;
  String _propertyTitle = '';
  String _propertyPrice = '';
  String _propertyLocation = '';
  final _secureStorage = const FlutterSecureStorage();
  Timer? _pollTimer;
  int _previousMessageCount = 0; // Track to detect new messages

  static const String apiUrl = 'https://houseriteapp-main-backend-production.up.railway.app/api/v1';

  @override
  void initState() {
    super.initState();
    _propertyTitle = widget.propertyTitle;
    _propertyPrice = widget.propertyPrice;
    _propertyLocation = widget.propertyLocation;
    _conversationId = widget.conversationId;
    
    if (_conversationId != null) {
      _loadMessages();
      _startPolling();
    } else {
      _createConversation();
    }
  }

  void _startPolling() {
    _pollTimer = Timer.periodic(const Duration(seconds: 3), (_) {
      _loadMessages();
    });
  }

  Future<void> _createConversation() async {
    try {
      final token = await _secureStorage.read(key: 'auth_token');
      if (token == null) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Please log in to contact support')),
        );
        Navigator.pop(context);
        return;
      }

      print('Creating conversation with:');
      print('- propertyId: ${widget.propertyId}');
      print('- propertyTitle: ${widget.propertyTitle}');
      print('- propertyLocation: ${widget.propertyLocation}');

      final response = await http.post(
        Uri.parse('$apiUrl/conversations'),
        headers: {
          'Authorization': 'Bearer $token',
          'Content-Type': 'application/json',
        },
        body: jsonEncode({
          'property_id': widget.propertyId,
          'property_title': widget.propertyTitle,
          'property_location': widget.propertyLocation,
        }),
      );

      print('Create conversation response: ${response.statusCode}');
      print('Response body: ${response.body}');

      if (response.statusCode == 200 || response.statusCode == 201) {
        final data = jsonDecode(response.body);
        print('Conversation created with ID: ${data['id']}');
        setState(() {
          _conversationId = data['id'];
          _isLoading = false;
        });
        _loadMessages();
        _startPolling();
      } else {
        String errorDetail = 'Failed to create conversation';
        try {
          final errorData = jsonDecode(response.body);
          errorDetail = errorData['detail'] ?? errorDetail;
        } catch (e) {
          errorDetail = 'Server error (${response.statusCode})';
        }
        throw Exception(errorDetail);
      }
    } catch (e) {
      print('Error creating conversation: $e');
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Error: ${e.toString()}'),
          duration: const Duration(seconds: 4),
        ),
      );
      setState(() => _isLoading = false);
    }
  }

  Future<void> _loadMessages() async {
    if (_conversationId == null) {
      print('Cannot load messages: _conversationId is null');
      return;
    }

    try {
      final token = await _secureStorage.read(key: 'auth_token');
      if (token == null) {
        print('Cannot load messages: no auth token');
        return;
      }

      print('Loading messages for conversation: $_conversationId');

      final response = await http.get(
        Uri.parse('$apiUrl/conversations/$_conversationId'),
        headers: {
          'Authorization': 'Bearer $token',
          'Content-Type': 'application/json',
        },
      );

      print('Load messages response: ${response.statusCode}');
      print('Response body: ${response.body}');

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        final messages = List<Map<String, dynamic>>.from(data['messages'] ?? []);
        
        print('Loaded ${messages.length} messages');

        messages.sort((a, b) {
          final aTime = DateTime.parse(a['timestamp'] as String);
          final bTime = DateTime.parse(b['timestamp'] as String);
          return aTime.compareTo(bTime);
        });

        // Check if there are new messages from admin
        if (messages.length > _previousMessageCount) {
          final newMessages = messages.sublist(_previousMessageCount);
          for (var msg in newMessages) {
            if (msg['is_admin'] == true) {
              // New message from admin
              _showMessagePopup(
                title: '💬 New Response from Support',
                message: msg['message']?.toString() ?? 'New response received',
              );
            }
          }
        }

        setState(() {
          _messages.clear();
          _messages.addAll(messages);
          _previousMessageCount = messages.length;
          _isLoading = false;
        });
        
        _markMessagesAsRead();
      } else {
        print('Error loading messages: HTTP ${response.statusCode}');
      }
    } catch (e) {
      print('Error loading messages: $e');
      setState(() {
        _isLoading = false;
      });
    }
  }

  void _showMessagePopup({
    required String title,
    required String message,
  }) async {
    // Check if user has message alerts enabled
    final messageAlertsEnabled = await _secureStorage.read(key: 'message_alerts_enabled');
    if (messageAlertsEnabled == 'false') return; // Don't show popup if disabled

    if (!mounted) return;
    
    showDialog(
      context: context,
      barrierDismissible: true,
      builder: (context) => AlertDialog(
        title: Text(
          title,
          style: const TextStyle(
            color: Colors.green,
            fontWeight: FontWeight.bold,
          ),
        ),
        content: Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: Colors.green[50],
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: Colors.green[300]!),
          ),
          child: Text(
            message,
            style: const TextStyle(fontSize: 14),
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

  Future<void> _markMessagesAsRead() async {
    if (_conversationId == null) return;

    try {
      final token = await _secureStorage.read(key: 'auth_token');
      if (token == null) return;

      final unreadIndices = <int>[];
      for (int i = 0; i < _messages.length; i++) {
        if (_messages[i]['is_admin'] == true && _messages[i]['is_read'] != true) {
          unreadIndices.add(i);
          _messages[i]['is_read'] = true;
        }
      }

      if (unreadIndices.isNotEmpty) {
        await http.put(
          Uri.parse('$apiUrl/conversations/$_conversationId/mark-read'),
          headers: {
            'Authorization': 'Bearer $token',
            'Content-Type': 'application/json',
          },
          body: jsonEncode({'message_indices': unreadIndices}),
        );
      }
    } catch (e) {
      print('Error marking messages as read: $e');
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _markMessagesAsRead();
    });
  }

  @override
  void dispose() {
    _messageController.dispose();
    _pollTimer?.cancel();
    super.dispose();
  }

  Future<void> _sendMessage() async {
    if (_messageController.text.trim().isEmpty || _conversationId == null) {
      return;
    }

    setState(() => _isSending = true);

    try {
      final token = await _secureStorage.read(key: 'auth_token');
      if (token == null) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Authentication required. Please log in again.')),
        );
        return;
      }

      final messageText = _messageController.text.trim();
      _messageController.clear();

      // Add locally first for instant feedback
      setState(() {
        _messages.add({
          'message': messageText,
          'is_admin': false,
          'timestamp': DateTime.now().toIso8601String(),
        });
      });

      final response = await http.post(
        Uri.parse('$apiUrl/conversations/$_conversationId/messages'),
        headers: {
          'Authorization': 'Bearer $token',
          'Content-Type': 'application/json',
        },
        body: jsonEncode({'message': messageText}),
      );

      print('Send message response: ${response.statusCode}');
      print('Response body: ${response.body}');

      if (response.statusCode != 200 && response.statusCode != 201) {
        // Remove the locally added message on error
        setState(() {
          _messages.removeLast();
        });
        
        String errorMessage = 'Failed to send message';
        try {
          final errorData = jsonDecode(response.body);
          errorMessage = errorData['detail'] ?? errorMessage;
        } catch (e) {
          errorMessage = 'Failed to send message (Status: ${response.statusCode})';
        }
        
        throw Exception(errorMessage);
      }
      
      // Success! Reload messages from server to verify it was saved
      print('Message sent successfully, reloading from server...');
      await _loadMessages();
    } catch (e) {
      print('Error sending message: $e');
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Failed to send message: ${e.toString()}'),
          duration: const Duration(seconds: 4),
          action: SnackBarAction(
            label: 'Retry',
            onPressed: _sendMessage,
          ),
        ),
      );
    } finally {
      setState(() => _isSending = false);
    }
  }

  String _formatMessageTime(dynamic timestamp) {
    try {
      final String timeString;

      // Handle both String and other types
      if (timestamp is String) {
        timeString = timestamp;
      } else {
        timeString = timestamp.toString();
      }

      // Parse the UTC timestamp and convert to local time
      final utcTime = DateTime.parse(timeString);
      final localTime = utcTime.toLocal();
      
      final hour = localTime.hour > 12 ? localTime.hour - 12 : (localTime.hour == 0 ? 12 : localTime.hour);
      final period = localTime.hour < 12 ? 'AM' : 'PM';
      return '${hour}:${localTime.minute.toString().padLeft(2, '0')} $period';
    } catch (e) {
      return 'Unknown time';
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      backgroundColor: theme.colorScheme.surface,
      appBar: AppBar(
        backgroundColor: theme.appBarTheme.backgroundColor,
        foregroundColor: theme.appBarTheme.foregroundColor,
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              _propertyTitle,
              style: const TextStyle(fontSize: 16),
              overflow: TextOverflow.ellipsis,
            ),
            Text(
              'Support Conversation',
              style: TextStyle(
                  fontSize: 12,
                  color: theme.colorScheme.onSurface.withOpacity(0.7),
              ),
            ),
          ],
        ),
      ),
      body: SafeArea(
          child: _isLoading
          ? Center(
              child: CircularProgressIndicator(
                color: theme.colorScheme.primary,
              ),
          )
          : Column(
              children: [
                // Property info header
                Container(
                  padding: const EdgeInsets.all(16.0),
                  color: theme.cardColor,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                      'About the property:',
                        style: TextStyle(
                        fontWeight: FontWeight.bold,
                        color: theme.colorScheme.onSurface,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                          '${_propertyTitle} in ${_propertyLocation}',
                        style: TextStyle(
                          color: theme.colorScheme.onSurface,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                          'Price: ${_propertyPrice}',
                          style: TextStyle(
                          color: theme.colorScheme.onSurface,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                          'ID: ${widget.propertyId}',
                        style: TextStyle(
                          color: theme.colorScheme.onSurface.withOpacity(0.7),
                        ),
                      ),
                    ],
                  ),
                ),
                // Messages list
                Expanded(
                  child: _messages.isEmpty
                      ? Center(
                        child: Text(
                          'Start a conversation about this property',
                          style: TextStyle(
                              color: theme.colorScheme.onSurface.withOpacity(0.5),
                          ),
                        ),
                      )
                      : ListView.builder(
                          padding: const EdgeInsets.all(16.0),
                          itemCount: _messages.length,
                          itemBuilder: (context, index) {
                            final message = _messages[index];
                            final timestamp = message['timestamp'];
                            final timeString = timestamp is String
                                ? timestamp
                                : timestamp?.toString() ?? '';
                            final isRead = message['is_read'] == true;

                            return _buildMessageBubble(
                              message: message['message']?.toString() ?? '',
                              isMe: (message['is_admin'] as bool?) == false,
                              // User messages are not from admin
                              time: _formatMessageTime(timeString),
                              isRead: isRead,
                              theme: theme,
                            );
                          },
                        ),
                ),

                // Message input
                Container(
                  padding: const EdgeInsets.fromLTRB(16.0, 12.0, 16.0, 16.0),
                  color: theme.cardColor,
                  child: Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: _messageController,
                          decoration: InputDecoration(
                            hintText: 'Type your message...',
                            hintStyle: TextStyle(
                              color: theme.colorScheme.onSurface.withOpacity(0.5),
                            ),
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(24.0),
                              borderSide: BorderSide(
                                color: theme.colorScheme.outline,
                              ),
                            ),
                            enabledBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(24.0),
                              borderSide: BorderSide(
                                color: theme.colorScheme.outline,
                              ),
                            ),
                            focusedBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(24.0),
                              borderSide: BorderSide(
                                color: theme.colorScheme.primary,
                              ),
                            ),
                            filled: true,
                            fillColor: theme.colorScheme.surface,
                            contentPadding: const EdgeInsets.symmetric(
                              horizontal: 16.0,
                              vertical: 12.0,
                            ),
                          ),
                          onSubmitted: (_) => _sendMessage(),
                        ),
                      ),
                      const SizedBox(width: 8.0),
                      IconButton(
                        icon: _isSending
                          ? SizedBox(
                              width: 20,
                              height: 20,
                              child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: theme.colorScheme.primary,
                              ),
                          )
                          : Icon(Icons.send,
                            color: theme.colorScheme.primary,
                          ),
                        onPressed: _isSending ? null : _sendMessage,
                      ),
                    ],
                  ),
                ),
              ],
            ),
      ),
    );
  }

  Widget _buildMessageBubble({
    required String message,
    required bool isMe,
    required String time,
    required bool isRead,
    required ThemeData theme,
  }) {
    return Container(
      margin: const EdgeInsets.symmetric(vertical: 4.0),
      child: Row(
        mainAxisAlignment: isMe ? MainAxisAlignment.end : MainAxisAlignment
            .start,
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          if (!isMe)
            CircleAvatar(
              radius: 12,
              backgroundColor: theme.colorScheme.primary,
              child: Icon(
                Icons.person,
                size: 14,
                color: theme.colorScheme.onPrimary,
              ),
            ),
          if (!isMe) const SizedBox(width: 8),
          Flexible(
            child: Container(
              padding: const EdgeInsets.symmetric(
                horizontal: 12.0,
                vertical: 8.0,
              ),
              decoration: BoxDecoration(
                color: isMe
                    ? theme.colorScheme.primary
                    : theme.colorScheme.surface,
                borderRadius: BorderRadius.circular(16.0),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.1),
                    blurRadius: 2.0,
                    offset: const Offset(0, 1),
                  ),
                ],
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    message,
                    style: TextStyle(
                      color: isMe ? theme.colorScheme.onPrimary : theme.colorScheme.onSurface,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        time,
                        style: TextStyle(
                          fontSize: 10.0,
                          color: isMe
                              ? theme.colorScheme.onPrimary.withOpacity(0.7)
                              : theme.colorScheme.onSurface.withOpacity(0.6),
                        ),
                      ),
                      if (isMe) const SizedBox(width: 4),
                      if (isMe && isRead)
                        Icon(
                          Icons.done_all,
                          size: 12,
                          color: theme.colorScheme.onPrimary.withOpacity(0.7),
                        ),
                      if (isMe && !isRead)
                        Icon(
                          Icons.check,
                          size: 12,
                          color: theme.colorScheme.onPrimary.withOpacity(0.7),
                        ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          if (isMe) const SizedBox(width: 8),
          if (isMe)
            CircleAvatar(
              radius: 12,
              backgroundColor: theme.colorScheme.primary,
              child: Icon(
                Icons.person,
                size: 14,
                color: theme.colorScheme.onPrimary,
              ),
            ),
        ],
      ),
    );
  }
}