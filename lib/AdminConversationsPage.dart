import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:intl/intl.dart';
import 'package:houseriteapp/Service/conversation_service.dart';


class AdminConversationsPage extends StatefulWidget {
  const AdminConversationsPage({super.key});

  @override
  State<AdminConversationsPage> createState() => _AdminConversationsPageState();
}

class _AdminConversationsPageState extends State<AdminConversationsPage> {
  final supabase = Supabase.instance.client;
  final GlobalKey<RefreshIndicatorState> _refreshIndicatorKey = GlobalKey<RefreshIndicatorState>();
  bool _isRefreshing = false;

  // Count unread user messages
  int _countUnreadUserMessages(Map<String, dynamic> conversation) {
    final messages = List<Map<String, dynamic>>.from(conversation['messages'] ?? []);
    return messages.where((message) =>
    message['is_admin'] == false &&
        message['is_read'] != true).length;
  }

  // Check if conversation is general support
  bool _isGeneralSupport(Map<String, dynamic> conversation) {
    final propertyId = conversation['property_id']?.toString() ?? '';
    return propertyId.startsWith('general_support_');
  }

  // Get display title for conversation
  String _getConversationTitle(Map<String, dynamic> conversation) {
    if (_isGeneralSupport(conversation)) {
      // Extract category from property_title for general support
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
    await Future.delayed(const Duration(milliseconds: 500));
    setState(() {
      _isRefreshing = false;
    });
  }

  Future<void> _handleRefresh() async {
    await Future.delayed(const Duration(milliseconds: 1000));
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
        child: StreamBuilder<List<Map<String, dynamic>>>(
          stream: supabase
              .from('conversations')
              .stream(primaryKey: ['id'])
              .order('last_message_time', ascending: false),
          builder: (context, snapshot) {
            if (_isRefreshing && snapshot.connectionState != ConnectionState.waiting) {
              return const Center(child: CircularProgressIndicator());
            }

            if (snapshot.hasError) {
              return Center(child: Text('Error: ${snapshot.error}'));
            }

            if (snapshot.connectionState == ConnectionState.waiting) {
              return const Center(child: CircularProgressIndicator());
            }

            final conversations = snapshot.data ?? [];

            if (conversations.isEmpty) {
              return SingleChildScrollView(
                physics: const AlwaysScrollableScrollPhysics(),
                child: SizedBox(
                  height: MediaQuery.of(context).size.height * 0.8,
                  child: const Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.chat_bubble_outline, size: 64, color: Colors.grey),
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
              );
            }

            return ListView.builder(
              physics: const AlwaysScrollableScrollPhysics(),
              itemCount: conversations.length,
              itemBuilder: (context, index) {
                final conversation = conversations[index];
                final lastMessageTime = DateTime.parse(conversation['last_message_time']);
                final formattedTime = DateFormat('MMM d, h:mm a').format(lastMessageTime);

                final isRead = conversation['is_read'] as bool?;
                final isUnread = isRead != true;
                final unreadCount = _countUnreadUserMessages(conversation);

                return Card(
                  margin: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  child: ListTile(
                    onTap: () {
                      Navigator.push(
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
                      ).then((_) {
                        // Mark as read when returning from conversation
                        if (isUnread) {
                          ConversationService.markAsRead(conversation['id']);
                        }
                      });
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
  final supabase = Supabase.instance.client;
  late Stream<List<Map<String, dynamic>>> _conversationStream;
  final List<Map<String, dynamic>> _localMessages = [];
  final GlobalKey<RefreshIndicatorState> _refreshIndicatorKey = GlobalKey<RefreshIndicatorState>();
  bool _isRefreshing = false;

  @override
  void initState() {
    super.initState();
    _conversationStream = supabase
        .from('conversations')
        .stream(primaryKey: ['id'])
        .eq('id', widget.conversationId)
        .map((list) => list.isNotEmpty ? [list.first] : []);

    // Mark conversation as read when opening
    _markConversationAsRead();
  }

  Future<void> _markConversationAsRead() async {
    try {
      await ConversationService.markAsRead(widget.conversationId);
    } catch (e) {
      print('Error marking conversation as read: $e');
    }
  }

  @override
  void dispose() {
    _messageController.dispose();
    super.dispose();
  }

  Future<void> _manualRefresh() async {
    setState(() {
      _isRefreshing = true;
    });
    await Future.delayed(const Duration(milliseconds: 500));
    setState(() {
      _isRefreshing = false;
    });
  }

  Future<void> _handleRefresh() async {
    await Future.delayed(const Duration(milliseconds: 1000));
  }

  String _formatMessageTime(dynamic timestamp) {
    try {
      final String timeString;
      if (timestamp is String) {
        timeString = timestamp;
      } else {
        timeString = timestamp.toString();
      }
      final time = DateTime.parse(timeString);
      return DateFormat('h:mm a').format(time);
    } catch (e) {
      return 'Unknown time';
    }
  }

  Future<void> _sendMessage() async {
    if (_messageController.text.trim().isEmpty) return;

    final user = supabase.auth.currentUser;
    if (user == null) return;

    final newMessage = {
      'message': _messageController.text.trim(),
      'sender_id': user.id,
      'is_admin': true,
      'timestamp': DateTime.now().toIso8601String(),
    };

    setState(() {
      _localMessages.add(newMessage);
    });

    _messageController.clear();

    try {
      await ConversationService.addMessage(
        conversationId: widget.conversationId,
        senderId: user.id,
        message: newMessage['message'] as String,
        isAdmin: true,
      );
    } catch (e) {
      setState(() {
        _localMessages.removeLast();
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Failed to send message: ${e.toString()}')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              widget.propertyTitle,
              style: const TextStyle(fontSize: 16),
            ),
            Text(
              widget.userName,
              style: const TextStyle(fontSize: 12),
            ),
            if (widget.isGeneralSupport)
              Text(
                'General Support',
                style: TextStyle(
                  fontSize: 10,
                  color: Colors.grey[600],
                ),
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
              child: RefreshIndicator(
                key: _refreshIndicatorKey,
                onRefresh: _handleRefresh,
                color: Theme.of(context).primaryColor,
                backgroundColor: Theme.of(context).scaffoldBackgroundColor,
                displacement: 40.0,
                strokeWidth: 2.0,
                child: StreamBuilder<List<Map<String, dynamic>>>(
                  stream: _conversationStream,
                  builder: (context, snapshot) {
                    if (_isRefreshing && snapshot.connectionState != ConnectionState.waiting) {
                      return const Center(child: CircularProgressIndicator());
                    }

                    if (snapshot.hasError) {
                      return Center(child: Text('Error: ${snapshot.error}'));
                    }

                    if (snapshot.connectionState == ConnectionState.waiting) {
                      return const Center(child: CircularProgressIndicator());
                    }

                    if (!snapshot.hasData || snapshot.data!.isEmpty) {
                      return SingleChildScrollView(
                        physics: const AlwaysScrollableScrollPhysics(),
                        child: SizedBox(
                          height: MediaQuery.of(context).size.height * 0.8,
                          child: const Center(child: Text('Conversation not found')),
                        ),
                      );
                    }

                    final conversation = snapshot.data!.first;
                    final messages = (conversation['messages'] as List?) ?? [];

                    // Sort messages by timestamp
                    messages.sort((a, b) {
                      final aTimestamp = a['timestamp']?.toString() ?? '';
                      final bTimestamp = b['timestamp']?.toString() ?? '';
                      try {
                        final aTime = DateTime.parse(aTimestamp);
                        final bTime = DateTime.parse(bTimestamp);
                        return aTime.compareTo(bTime);
                      } catch (e) {
                        return aTimestamp.compareTo(bTimestamp);
                      }
                    });

                    // Combine server messages with local messages
                    final allMessages = [...messages, ..._localMessages];
                    allMessages.sort((a, b) {
                      final aTimestamp = a['timestamp']?.toString() ?? '';
                      final bTimestamp = b['timestamp']?.toString() ?? '';
                      try {
                        final aTime = DateTime.parse(aTimestamp);
                        final bTime = DateTime.parse(bTimestamp);
                        return aTime.compareTo(bTime);
                      } catch (e) {
                        return aTimestamp.compareTo(bTimestamp);
                      }
                    });

                    return ListView.builder(
                      padding: const EdgeInsets.all(16),
                      reverse: false,
                      physics: const AlwaysScrollableScrollPhysics(),
                      itemCount: allMessages.length,
                      itemBuilder: (context, index) {
                        final message = allMessages[index];
                        final isAdmin = message['is_admin'] == true;

                        return _buildMessageBubble(
                          message: message['message']?.toString() ?? '',
                          isMe: isAdmin,
                          time: _formatMessageTime(message['timestamp']),
                        );
                      },
                    );
                  },
                ),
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
                  Text(
                    time,
                    style: const TextStyle(fontSize: 12, color: Colors.grey),
                  ),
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
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(24),
                ),
                contentPadding: const EdgeInsets.symmetric(horizontal: 16),
              ),
              onSubmitted: (_) => _sendMessage(),
            ),
          ),
          IconButton(
            icon: const Icon(Icons.send, color: Colors.blue),
            onPressed: _sendMessage,
          ),
        ],
      ),
    );
  }
}