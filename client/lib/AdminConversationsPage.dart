import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'dart:async';

class AdminConversationsPage extends StatefulWidget {
  const AdminConversationsPage({super.key});

  @override
  State<AdminConversationsPage> createState() => _AdminConversationsPageState();
}

class _AdminConversationsPageState extends State<AdminConversationsPage> {
  final _secureStorage = const FlutterSecureStorage();
  final GlobalKey<RefreshIndicatorState> _refreshIndicatorKey =
      GlobalKey<RefreshIndicatorState>();
  bool _isRefreshing = false;
  List<Map<String, dynamic>> _conversations = [];
  Timer? _pollTimer;

  static const String apiUrl = 'https://houseriteapp-main-backend-production.up.railway.app/api/v1';

  @override
  void initState() {
    super.initState();
    _loadConversations();
    _startPolling();
  }

  void _startPolling() {
    _pollTimer = Timer.periodic(const Duration(seconds: 5), (_) {
      _loadConversations();
    });
  }

  Future<void> _loadConversations() async {
    try {
      final token = await _secureStorage.read(key: 'auth_token');
      if (token == null) return;

      final response = await http.get(
        Uri.parse('$apiUrl/admin/conversations'),
        headers: {
          'Authorization': 'Bearer $token',
          'Content-Type': 'application/json',
        },
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body) as List;
        setState(() {
          _conversations = data.cast<Map<String, dynamic>>();
          // Sort by last message time
          _conversations.sort((a, b) {
            final timeA = DateTime.parse(a['last_message_time'] ?? '');
            final timeB = DateTime.parse(b['last_message_time'] ?? '');
            return timeB.compareTo(timeA);
          });
        });
        
        // Debug logging
        print('👥 Admin loaded ${_conversations.length} conversations');
        for (var i = 0; i < _conversations.length && i < 3; i++) {
          final conv = _conversations[i];
          final unreadCount = conv['unread_count'] ?? 0;
          print('  - ${_getConversationTitle(conv)}: $unreadCount unread messages');
        }
      }
    } catch (e) {
      print('Error loading conversations: $e');
    }
  }

  // Count unread user messages
  // Note: This function is no longer used as we now use the unread_count from the API response
  int _countUnreadUserMessages(Map<String, dynamic> conversation) {
    final messages = List<Map<String, dynamic>>.from(conversation['messages'] ?? []);
    
    int unreadCount = 0;
    for (var message in messages) {
      final isAdmin = message['is_admin'];
      final isRead = message['is_read'];
      
      // Check if message is from user (not admin)
      bool fromUser = false;
      if (isAdmin is bool) {
        fromUser = !isAdmin;
      } else if (isAdmin is String) {
        fromUser = isAdmin.toLowerCase() != 'true';
      } else if (isAdmin == false || isAdmin == 0) {
        fromUser = true;
      }
      
      // Check if message is unread
      bool unread = false;
      if (isRead == null || isRead == false) {
        unread = true;
      } else if (isRead is String) {
        unread = isRead.toLowerCase() != 'true';
      }
      
      if (fromUser && unread) {
        unreadCount++;
      }
    }
    
    return unreadCount;
  }

  // Check if conversation is general support
  bool _isGeneralSupport(Map<String, dynamic> conversation) {
    final propertyId = conversation['property_id']?.toString() ?? '';
    return propertyId.startsWith('general_support_');
  }

  // Get display title for conversation
  String _getConversationTitle(Map<String, dynamic> conversation) {
    if (_isGeneralSupport(conversation)) {
      final propertyTitle = conversation['property_title']?.toString() ?? 'Support';
      return propertyTitle.replaceAll(' Support', '');
    }
    return conversation['property_title']?.toString() ?? 'Unknown Property';
  }

  // Get display subtitle for conversation
  String _getConversationSubtitle(Map<String, dynamic> conversation) {
    final userName = conversation['user_name']?.toString() ?? 'User';
    final userEmail = conversation['user_email']?.toString() ?? '';

    if (_isGeneralSupport(conversation)) {
      return '$userName ($userEmail) - General Support';
    }

    final propertyLocation = conversation['property_location']?.toString() ?? '';
    return '$userName ($userEmail) - $propertyLocation';
  }

  Future<void> _manualRefresh() async {
    setState(() {
      _isRefreshing = true;
    });
    await _loadConversations();
    setState(() {
      _isRefreshing = false;
    });
  }

  Future<void> _handleRefresh() async {
    await _loadConversations();
  }

  @override
  void dispose() {
    _pollTimer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('User Conversations'),
        actions: [
          IconButton(
            icon: _isRefreshing
                ? const SizedBox(
              width: 20,
              height: 20,
              child: CircularProgressIndicator(
                strokeWidth: 2,
                valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
              ),
            )
                : const Icon(Icons.refresh),
            onPressed: _isRefreshing ? null : _manualRefresh,
            tooltip: 'Refresh conversations',
          ),
        ],
      ),
      body: RefreshIndicator(
        key: _refreshIndicatorKey,
        onRefresh: _handleRefresh,
        color: Theme.of(context).primaryColor,
        backgroundColor: Theme.of(context).scaffoldBackgroundColor,
        displacement: 40.0,
        strokeWidth: 2.0,
        child: _conversations.isEmpty
            ? SingleChildScrollView(
              physics: const AlwaysScrollableScrollPhysics(),
              child: SizedBox(
                height: MediaQuery.of(context).size.height * 0.8,
                child: const Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.chat_bubble_outline,
                          size: 64, color: Colors.grey),
                      SizedBox(height: 16),
                      Text('No conversations yet'),
                      SizedBox(height: 8),
                      Text(
                        'User conversations will appear here',
                        style: TextStyle(color: Colors.grey, fontSize: 12),
                      ),
                    ],
                  ),
                ),
              ),
            )
            : ListView.builder(
              physics: const AlwaysScrollableScrollPhysics(),
              itemCount: _conversations.length,
              itemBuilder: (context, index) {
                final conversation = _conversations[index];
                final lastMessageTime = DateTime.parse(
                    conversation['last_message_time'] ?? DateTime.now().toIso8601String());
                final formattedTime = DateFormat('MMM d, h:mm a').format(lastMessageTime);

                final isRead = conversation['is_read'] as bool?;
                final isUnread = isRead != true;
                final unreadCount = conversation['unread_count'] ?? 0;

                return Card(
                  margin: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  child: ListTile(
                    onTap: () async {
                      await Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) => AdminConversationDetailPage(
                            conversationId: conversation['id'],
                            propertyTitle: _getConversationTitle(conversation),
                            userName: conversation['user_name'] ?? 'User',
                            userEmail: conversation['user_email'] ?? '',
                            isGeneralSupport: _isGeneralSupport(conversation),
                          ),
                        ),
                      );
                      // Refresh conversations when returning from detail page
                      if (mounted) {
                        await _loadConversations();
                      }
                    },
                    leading: CircleAvatar(
                      backgroundColor: _isGeneralSupport(conversation)
                          ? Colors.orange[100]
                          : Colors.blue[100],
                      child: Icon(
                        _isGeneralSupport(conversation)
                            ? Icons.support
                            : Icons.home,
                        color: _isGeneralSupport(conversation)
                            ? Colors.orange
                            : Colors.blue,
                      ),
                    ),
                    title: Text(
                      _getConversationTitle(conversation),
                      style: TextStyle(
                        fontWeight: isUnread ? FontWeight.bold : FontWeight.normal,
                      ),
                    ),
                    subtitle: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          _getConversationSubtitle(conversation),
                          style: TextStyle(
                            fontWeight: isUnread ? FontWeight.bold : FontWeight.normal,
                          ),
                        ),
                        Text(
                          conversation['last_message']?.toString() ?? '',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontWeight: isUnread ? FontWeight.bold : FontWeight.normal,
                          ),
                        ),
                      ],
                    ),
                    trailing: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Text(
                          formattedTime,
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: isUnread ? FontWeight.bold : FontWeight.normal,
                            color: isUnread ? Colors.blue : Colors.grey,
                          ),
                        ),
                        if (unreadCount > 0)
                          Container(
                            margin: const EdgeInsets.only(top: 4),
                            padding: const EdgeInsets.all(6),
                            decoration: const BoxDecoration(
                              color: Colors.red,
                              shape: BoxShape.circle,
                            ),
                            child: Text(
                              unreadCount.toString(),
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 10,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                );
              },
            ),
      ),
    );
  }
}

class AdminConversationDetailPage extends StatefulWidget {
  final String conversationId;
  final String propertyTitle;
  final String userName;
  final String userEmail;
  final bool isGeneralSupport;

  const AdminConversationDetailPage({
    super.key,
    required this.conversationId,
    required this.propertyTitle,
    required this.userName,
    required this.userEmail,
    this.isGeneralSupport = false,
  });

  @override
  State<AdminConversationDetailPage> createState() => _AdminConversationDetailPageState();
}

class _AdminConversationDetailPageState extends State<AdminConversationDetailPage> {
  final TextEditingController _messageController = TextEditingController();
  final _secureStorage = const FlutterSecureStorage();
  List<Map<String, dynamic>> _messages = [];
  final List<Map<String, dynamic>> _localMessages = [];
  bool _isLoading = true;
  bool _isRefreshing = false;
  bool _isSending = false; // Add this flag to prevent duplicate submissions
  Timer? _pollTimer;
  int _previousMessageCount = 0; // Track previous message count to detect new messages
  static const String apiUrl = 'https://houseriteapp-main-backend-production.up.railway.app/api/v1';

  @override
  void initState() {
    super.initState();
    _loadMessages();
    _markConversationAsRead();
    _startPolling();
  }

  Future<void> _loadMessages() async {
    try {
      final token = await _secureStorage.read(key: 'auth_token');
      if (token == null) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Authentication required')),
          );
        }
        return;
      }

      final response = await http.get(
        Uri.parse('$apiUrl/admin/conversations/${widget.conversationId}'),
        headers: {
          'Authorization': 'Bearer $token',
          'Content-Type': 'application/json',
        },
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        final messages = (data['messages'] as List?) ?? [];
        messages.sort((a, b) {
          final aTime = DateTime.parse(a['timestamp'] ?? '');
          final bTime = DateTime.parse(b['timestamp'] ?? '');
          return aTime.compareTo(bTime);
        });

        if (mounted) {
          // Check if there's a new message from the user
          if (messages.length > _previousMessageCount) {
            final newMessages = messages.sublist(_previousMessageCount);
            for (var msg in newMessages) {
              if (msg['is_admin'] != true) {
                // New message from user
                _showMessagePopup(
                  title: '📩 New Message',
                  message: msg['message']?.toString() ?? 'New message received',
                  sender: widget.userName,
                  isUserMessage: true,
                );
              }
            }
          }

          setState(() {
            _messages = messages.cast<Map<String, dynamic>>();
            _previousMessageCount = messages.length;
            _localMessages.clear(); // Clear local messages after reload from server
            _isLoading = false;
          });
        }
      } else {
        if (mounted) {
          setState(() => _isLoading = false);
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Failed to load messages')),
          );
        }
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isLoading = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error: $e')),
        );
      }
    }
  }

  void _showMessagePopup({
    required String title,
    required String message,
    required String sender,
    required bool isUserMessage,
  }) async {
    // Check if admin has message alerts enabled
    final messageAlertsEnabled = await _secureStorage.read(key: 'admin_message_alerts_enabled');
    if (messageAlertsEnabled == 'false') return; // Don't show popup if disabled

    if (!mounted) return;
    
    showDialog(
      context: context,
      barrierDismissible: true,
      builder: (context) => AlertDialog(
        title: Text(
          title,
          style: TextStyle(
            color: isUserMessage ? Colors.blue : Colors.green,
            fontWeight: FontWeight.bold,
          ),
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'From: $sender',
              style: TextStyle(
                fontSize: 12,
                color: Colors.grey[600],
                fontWeight: FontWeight.w500,
              ),
            ),
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.grey[100],
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: Colors.grey[300]!),
              ),
              child: Text(
                message,
                style: const TextStyle(fontSize: 14),
              ),
            ),
          ],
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

  void _startPolling() {
    _pollTimer = Timer.periodic(const Duration(seconds: 5), (_) {
      if (mounted) {
        _loadMessages();
      }
    });
  }

  Future<void> _markConversationAsRead() async {
    try {
      final token = await _secureStorage.read(key: 'auth_token');
      if (token == null) return;

      await http.put(
        Uri.parse('$apiUrl/admin/conversations/${widget.conversationId}/mark-read'),
        headers: {
          'Authorization': 'Bearer $token',
          'Content-Type': 'application/json',
        },
      );
    } catch (e) {
      print('Error marking conversation as read: $e');
    }
  }

  @override
  void dispose() {
    _messageController.dispose();
    _pollTimer?.cancel();
    super.dispose();
  }

  Future<void> _manualRefresh() async {
    setState(() => _isRefreshing = true);
    await _loadMessages();
    if (mounted) {
      setState(() => _isRefreshing = false);
    }
  }

  String _formatMessageTime(dynamic timestamp) {
    try {
      final String timeString = timestamp is String ? timestamp : timestamp.toString();
      final utcTime = DateTime.parse(timeString);
      final localTime = utcTime.toLocal();
      return DateFormat('h:mm a').format(localTime);
    } catch (e) {
      return 'Unknown time';
    }
  }

  Future<void> _sendMessage() async {
    if (_messageController.text.trim().isEmpty) return;
    
    // Prevent duplicate submissions
    if (_isSending) {
      print('Message send already in progress, ignoring duplicate request');
      return;
    }

    final messageText = _messageController.text.trim();
    final newMessage = {
      'message': messageText,
      'is_admin': true,
      'timestamp': DateTime.now().toIso8601String(),
    };

    setState(() {
      _isSending = true;
      _localMessages.add(newMessage);
    });

    _messageController.clear();

    try {
      final token = await _secureStorage.read(key: 'auth_token');
      if (token == null) {
        setState(() {
          _isSending = false;
          _localMessages.removeLast();
        });
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Authentication required')),
        );
        return;
      }

      print('Sending admin message: $messageText');

      final response = await http.post(
        Uri.parse('$apiUrl/admin/conversations/${widget.conversationId}/messages'),
        headers: {
          'Authorization': 'Bearer $token',
          'Content-Type': 'application/json',
        },
        body: jsonEncode({'message': messageText, 'is_admin': true}),
      );

      print('Admin message send response: ${response.statusCode}');

      if (response.statusCode == 201 || response.statusCode == 200) {
        print('Admin message sent successfully');
        await _loadMessages();
      } else {
        if (mounted) {
          setState(() => _localMessages.removeLast());
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Failed to send message')),
          );
        }
      }
    } catch (e) {
      print('Error sending admin message: $e');
      if (mounted) {
        setState(() => _localMessages.removeLast());
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error: $e')),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isSending = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(widget.propertyTitle, style: const TextStyle(fontSize: 16)),
            Text(widget.userName, style: const TextStyle(fontSize: 12)),
            if (widget.isGeneralSupport)
              Text(
                'General Support',
                style: TextStyle(fontSize: 10, color: Colors.grey[600]),
              ),
          ],
        ),
        actions: [
          IconButton(
            icon: _isRefreshing
                ? const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                    ),
                  )
                : const Icon(Icons.refresh),
            onPressed: _isRefreshing ? null : _manualRefresh,
            tooltip: 'Refresh messages',
          ),
        ],
      ),
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: _isLoading
                  ? const Center(child: CircularProgressIndicator())
                  : (_messages.isEmpty && _localMessages.isEmpty)
                      ? const Center(child: Text('No messages yet'))
                      : ListView.builder(
                          padding: const EdgeInsets.all(16),
                          itemCount: _messages.length + _localMessages.length,
                          itemBuilder: (context, index) {
                            final allMessages = [..._messages, ..._localMessages];
                            final message = allMessages[index];
                            final isAdmin = message['is_admin'] == true;

                            return _buildMessageBubble(
                              message: message['message']?.toString() ?? '',
                              isMe: isAdmin,
                              time: _formatMessageTime(message['timestamp']),
                            );
                          },
                        ),
            ),
            _buildMessageInput(),
          ],
        ),
      ),
    );
  }

  Widget _buildMessageBubble({
    required String message,
    required bool isMe,
    required String time,
  }) {
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      child: Row(
        mainAxisAlignment: isMe ? MainAxisAlignment.end : MainAxisAlignment.start,
        children: [
          if (!isMe)
            CircleAvatar(
              radius: 16,
              backgroundColor: Colors.grey[300],
              child: const Icon(Icons.person, size: 18, color: Colors.grey),
            ),
          if (!isMe) const SizedBox(width: 8),
          Flexible(
            child: Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: isMe ? Colors.blue[100] : Colors.grey[200],
                borderRadius: BorderRadius.circular(12),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(message),
                  const SizedBox(height: 4),
                  Text(time, style: const TextStyle(fontSize: 12, color: Colors.grey)),
                ],
              ),
            ),
          ),
          if (isMe) const SizedBox(width: 8),
          if (isMe)
            CircleAvatar(
              radius: 16,
              backgroundColor: Colors.blue[500],
              child: const Icon(Icons.person, size: 18, color: Colors.white),
            ),
        ],
      ),
    );
  }

  Widget _buildMessageInput() {
    return Container(
      padding: const EdgeInsets.fromLTRB(16.0, 8.0, 16.0, 16.0),
      child: Row(
        children: [
          Expanded(
            child: TextField(
              controller: _messageController,
              decoration: InputDecoration(
                hintText: 'Type your message...',
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(24)),
                contentPadding: const EdgeInsets.symmetric(horizontal: 16),
              ),
              onSubmitted: (_) => _sendMessage(),
            ),
          ),
          IconButton(
            icon: const Icon(Icons.send, color: Colors.blue),
            onPressed: _isSending ? null : _sendMessage,
            tooltip: _isSending ? 'Sending...' : 'Send message',
          ),
        ],
      ),
    );
  }
}