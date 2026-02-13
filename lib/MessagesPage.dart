import 'package:flutter/material.dart';
import 'package:houseriteapp/ContactSupportPage.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'dart:async';
import 'package:houseriteapp/Service/conversation_service.dart';
import 'package:intl/intl.dart';

class MessagesPage extends StatefulWidget {
  const MessagesPage({super.key});

  @override
  State<MessagesPage> createState() => _MessagesPageState();
}

class _MessagesPageState extends State<MessagesPage> {
  late Stream<List<Map<String, dynamic>>> _conversationsStream;
  final supabase = Supabase.instance.client;
  StreamSubscription<List<Map<String, dynamic>>>? _conversationSubscription;
  final bool _debugMode = true; // Toggle this to enable/disable debug logs

  // Refresh control variables
  bool _isRefreshing = false;
  final GlobalKey<RefreshIndicatorState> _refreshIndicatorKey = GlobalKey<RefreshIndicatorState>();

  @override
  void initState() {
    super.initState();
    _loadConversations();
    _logDebug('MessagesPage initialized');
  }

  @override
  void dispose() {
    _conversationSubscription?.cancel();
    super.dispose();
    _logDebug('MessagesPage disposed');
  }

  void _logDebug(String message) {
    if (_debugMode) {
      print('DEBUG: $message');
    }
  }

  void _loadConversations() {
    final user = supabase.auth.currentUser;
    if (user == null) {
      _logDebug('No user logged in');
      return;
    }

    _logDebug('Loading conversations for user: ${user.id}');

    _conversationsStream = supabase
        .from('conversations')
        .stream(primaryKey: ['id'])
        .eq('user_id', user.id)
        .order('last_message_time', ascending: false);
  }

  // Manual refresh function
  Future<void> _handleManualRefresh() async {
    _logDebug('Manual refresh triggered');
    setState(() {
      _isRefreshing = true;
    });

    // Simulate a brief delay to show the loading indicator
    await Future.delayed(const Duration(milliseconds: 500));

    // Reload conversations
    setState(() {
      _loadConversations();
      _isRefreshing = false;
    });

    _logDebug('Manual refresh completed');
  }

  // Pull-to-refresh function
  Future<void> _handlePullToRefresh() async {
    _logDebug('Pull-to-refresh triggered');
    setState(() {
      _isRefreshing = true;
    });

    // Simulate network delay
    await Future.delayed(const Duration(milliseconds: 800));

    // Reload conversations
    setState(() {
      _loadConversations();
      _isRefreshing = false;
    });

    _logDebug('Pull-to-refresh completed');
  }

  // Count unread admin messages in a conversation
  int _countUnreadAdminMessages(Map<String, dynamic> conversation) {
    final user = supabase.auth.currentUser;
    final messages = List<Map<String, dynamic>>.from(conversation['messages'] ?? []);

    final unreadCount = messages.where((message) =>
    message['is_admin'] == true && // Message is from admin
        message['is_read'] != true &&  // Message is not read
        message['sender_id'] != user?.id // Make sure it's not sent by user
    ).length;

    _logDebug('Conversation ${conversation['property_title']} has $unreadCount unread admin messages');
    return unreadCount;
  }

  // Check if conversation has unread admin messages
  bool _hasUnreadAdminMessages(Map<String, dynamic> conversation) {
    final hasUnread = _countUnreadAdminMessages(conversation) > 0;
    return hasUnread;
  }

  Future<void> _markMessagesAsRead(String conversationId) async {
    try {
      _logDebug('Marking messages as read for conversation: $conversationId');

      final conversation = await supabase
          .from('conversations')
          .select()
          .eq('id', conversationId)
          .single();

      final messages = List<Map<String, dynamic>>.from(conversation['messages'] ?? []);
      final List<int> adminMessageIndices = [];
      final user = supabase.auth.currentUser;

      for (int i = 0; i < messages.length; i++) {
        // Mark admin messages as read (messages not sent by current user)
        if (messages[i]['sender_id'] != user?.id && messages[i]['is_read'] != true) {
          adminMessageIndices.add(i);
          _logDebug('Marking message $i as read (admin message)');
        }
      }

      if (adminMessageIndices.isNotEmpty) {
        _logDebug('Found ${adminMessageIndices.length} messages to mark as read');
        await ConversationService.markMessagesAsRead(conversationId, adminMessageIndices);
        _logDebug('Messages marked as read successfully');
      } else {
        _logDebug('No messages to mark as read');
      }
    } catch (e) {
      _logDebug('Error marking messages as read: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    final user = supabase.auth.currentUser;

    if (user == null) {
      return Scaffold(
        appBar: AppBar(
          title: const Text('Messages'),
          backgroundColor: Colors.white,
          elevation: 0,
          iconTheme: const IconThemeData(color: Colors.black),
          titleTextStyle: const TextStyle(
            color: Colors.black,
            fontSize: 20,
            fontWeight: FontWeight.bold,
          ),
        ),
        body: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                Icons.forum_outlined,
                size: 64,
                color: Colors.grey[400],
              ),
              const SizedBox(height: 16),
              const Text(
                'Please log in to view messages',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: Colors.grey,
                ),
              ),
            ],
          ),
        ),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('Messages'),
        backgroundColor: Colors.white,
        elevation: 0,
        iconTheme: const IconThemeData(color: Colors.black),
        titleTextStyle: const TextStyle(
          color: Colors.black,
          fontSize: 20,
          fontWeight: FontWeight.bold,
        ),
        // Manual refresh button in top-right corner
        actions: [
          IconButton(
            icon: _isRefreshing
                ? SizedBox(
              width: 20,
              height: 20,
              child: CircularProgressIndicator(
                strokeWidth: 2,
                valueColor: AlwaysStoppedAnimation<Color>(Colors.grey[600]!),
              ),
            )
                : const Icon(Icons.refresh),
            onPressed: _isRefreshing ? null : _handleManualRefresh,
            tooltip: 'Refresh conversations',
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: StreamBuilder<List<Map<String, dynamic>>>(
        stream: _conversationsStream,
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return Center(
              child: Text('Error: ${snapshot.error}'),
            );
          }

          // Show loading indicator when refreshing
          if (_isRefreshing && snapshot.connectionState == ConnectionState.waiting) {
            return const Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  CircularProgressIndicator(),
                  SizedBox(height: 16),
                  Text('Refreshing conversations...'),
                ],
              ),
            );
          }

          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          if (!snapshot.hasData || snapshot.data!.isEmpty) {
            return RefreshIndicator(
              key: _refreshIndicatorKey,
              onRefresh: _handlePullToRefresh,
              child: SingleChildScrollView(
                physics: const AlwaysScrollableScrollPhysics(),
                child: SizedBox(
                  height: MediaQuery.of(context).size.height,
                  child: _buildEmptyState(),
                ),
              ),
            );
          }

          final conversations = snapshot.data!;

          return RefreshIndicator(
            key: _refreshIndicatorKey,
            onRefresh: _handlePullToRefresh,
            child: ListView.builder(
              physics: const AlwaysScrollableScrollPhysics(), // Required for pull-to-refresh
              itemCount: conversations.length,
              itemBuilder: (context, index) {
                final conversation = conversations[index];
                final lastMessageTime = DateTime.parse(conversation['last_message_time'] ?? DateTime.now().toIso8601String());
                final formattedTime = _formatTime(lastMessageTime);

                final hasUnreadMessages = _hasUnreadAdminMessages(conversation);
                final unreadCount = _countUnreadAdminMessages(conversation);

                return Container(
                  margin: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: hasUnreadMessages ? Colors.blue[50] : Colors.white,
                    borderRadius: BorderRadius.circular(8),
                    border: hasUnreadMessages
                        ? Border.all(color: Colors.blue[300]!, width: 1)
                        : null,
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withOpacity(0.1),
                        blurRadius: 2,
                        offset: const Offset(0, 1),
                      ),
                    ],
                  ),
                  child: ListTile(
                    onTap: () async {
                      await Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) => ContactSupportPage(
                            propertyTitle: conversation['property_title'] ?? 'Unknown Property',
                            propertyPrice: conversation['property_price'] ?? '',
                            propertyLocation: conversation['property_location'] ?? '',
                            propertyId: conversation['property_id'] ?? '',
                            conversationId: conversation['id'],
                          ),
                        ),
                      );
                      // Mark as read when returning from conversation
                      if (hasUnreadMessages && conversation['id'] != null) {
                        await _markMessagesAsRead(conversation['id']);
                      }
                      // Refresh the conversations
                      setState(() {
                        _loadConversations();
                      });
                    },
                    leading: Container(
                      width: 48,
                      height: 48,
                      decoration: BoxDecoration(
                        color: hasUnreadMessages ? Colors.blue[100] : Colors.grey[200],
                        shape: BoxShape.circle,
                      ),
                      child: Icon(
                        Icons.support_agent,
                        color: hasUnreadMessages ? Colors.blue[800] : Colors.grey[600],
                        size: 24,
                      ),
                    ),
                    title: Text(
                      conversation['property_title'] ?? 'Unknown Property',
                      style: TextStyle(
                        fontWeight: hasUnreadMessages ? FontWeight.bold : FontWeight.normal,
                        color: hasUnreadMessages ? Colors.blue[900] : Colors.black87,
                        fontSize: 16,
                      ),
                    ),
                    subtitle: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          conversation['last_message'] ?? 'No messages',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontWeight: hasUnreadMessages ? FontWeight.w600 : FontWeight.normal,
                            color: hasUnreadMessages ? Colors.blue[800] : Colors.grey[700],
                            fontSize: 14,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          conversation['property_location'] ?? '',
                          style: TextStyle(
                            fontSize: 12,
                            color: Colors.grey[600],
                          ),
                        ),
                      ],
                    ),
                    trailing: Container(
                      constraints: BoxConstraints(
                        maxHeight: 48, // Match the ListTile height
                      ),
                      child: Column(
                        mainAxisSize: MainAxisSize.min, // Use min to fit content
                        mainAxisAlignment: MainAxisAlignment.center,
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Text(
                            formattedTime,
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: hasUnreadMessages ? FontWeight.bold : FontWeight.normal,
                              color: hasUnreadMessages ? Colors.blue[800] : Colors.grey[600],
                            ),
                          ),
                          if (hasUnreadMessages) ...[
                            const SizedBox(height: 2), // Reduced spacing
                            Container(
                              padding: const EdgeInsets.all(4), // Reduced padding
                              decoration: const BoxDecoration(
                                color: Colors.blue,
                                shape: BoxShape.circle,
                              ),
                              child: Text(
                                unreadCount > 9 ? '9+' : unreadCount.toString(),
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 10, // Reduced font size
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                    contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                  ),
                );
              },
            ),
          );
        },
      ),
    );
  }

  String _formatTime(DateTime time) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final messageDate = DateTime(time.year, time.month, time.day);

    if (messageDate.isAtSameMomentAs(today)) {
      return DateFormat('h:mm a').format(time);
    } else if (messageDate.isAfter(today.subtract(const Duration(days: 7)))) {
      return DateFormat('EEE').format(time);
    } else {
      return DateFormat('MMM d').format(time);
    }
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.forum_outlined,
            size: 64,
            color: Colors.grey[400],
          ),
          const SizedBox(height: 16),
          const Text(
            'No conversations yet',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: Colors.grey,
            ),
          ),
          const SizedBox(height: 8),
          const Padding(
            padding: EdgeInsets.symmetric(horizontal: 40),
            child: Text(
              'When you contact support about a property, your conversations will appear here.',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: Colors.grey,
              ),
            ),
          ),
        ],
      ),
    );
  }
}