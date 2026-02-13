import 'package:flutter/material.dart';
import 'package:houseriteapp/Service/conversation_service.dart';
import 'supabase_client.dart';
import 'dart:async';
import 'package:provider/provider.dart';
import 'package:houseriteapp/ThemeProvider.dart';

class ContactSupportPage extends StatefulWidget {
  final String propertyTitle;
  final String propertyPrice;
  final String propertyLocation;
  final String propertyId;
  final String? conversationId; // Add this

  const ContactSupportPage({
    super.key,
    required this.propertyTitle,
    required this.propertyPrice,
    required this.propertyLocation,
    required this.propertyId,
    this.conversationId, // Add this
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
  StreamSubscription<List<Map<String, dynamic>>>? _conversationSubscription;

  @override
  void initState() {
    super.initState();
    _loadPropertyDetails();
    _loadOrCreateConversation();
  }

  Future<void> _loadPropertyDetails() async {
    try {
      final property = await supabase
          .from('properties')
          .select()
          .eq('uid', widget.propertyId)
          .single();

      setState(() {
        _propertyTitle = property['title'] ?? 'Unknown Property';
        _propertyPrice = property['price']?.toString() ?? '';
        _propertyLocation = property['location'] ?? '';
      });
    } catch (e) {
      print('Error loading property details: $e');
      setState(() {
        _propertyTitle = 'Unknown Property';
      });
    }
  }


  Future<void> _loadOrCreateConversation() async {
    final user = supabase.auth.currentUser;
    if (user == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please log in to contact support')),
      );
      Navigator.pop(context);
      return;
    }

    try {
      // Check if conversation already exists for this property
      final existingConversations = await supabase
          .from('conversations')
          .select()
          .eq('user_id', user.id)
          .eq('property_id', widget.propertyId)
          .order('last_message_time', ascending: false);

      if (existingConversations.isNotEmpty) {
        _conversationId = existingConversations.first['id'];
        _loadMessages();
      } else {
        // Get user profile safely
        String userName = 'User';
        try {
          final userProfile = await supabase
              .from('users')
              .select()
              .eq('uid', user.id)
              .maybeSingle();

          if (userProfile != null && userProfile['first_name'] != null) {
            userName = userProfile['first_name'];
          }
        } catch (e) {
          print('Error fetching user profile: $e');
          // Continue with default name
        }

        _conversationId = await ConversationService.createNewConversation(
          propertyId: widget.propertyId,
          propertyTitle: widget.propertyTitle,
          propertyPrice: widget.propertyPrice,
          propertyLocation: widget.propertyLocation,
          userId: user.id,
          userName: userName,
          userEmail: user.email ?? '',
          initialMessage: 'Hello! Thanks for your interest in this property. How can I help you?',
        );

        _loadMessages();
      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error loading conversation: ${e.toString()}')),
      );
    } finally {
      setState(() {
        _isLoading = false;
      });
    }
  }

  // In ContactSupportPage.dart - Update the _markMessagesAsRead method
  void _markMessagesAsRead() {
    if (_conversationId == null) return;

    final user = supabase.auth.currentUser;
    if (user == null) return;

    final List<int> messageIndices = [];
    for (int i = 0; i < _messages.length; i++) {
      final message = _messages[i];
      // Mark admin messages as read for users (messages not sent by current user)
      if (user.id != message['sender_id'] && message['is_read'] != true) {
        messageIndices.add(i);
        _messages[i]['is_read'] = true; // Update locally
      }
    }

    if (messageIndices.isNotEmpty) {
      ConversationService.markMessagesAsRead(_conversationId!, messageIndices);
    }
  }

// Call this when the page is focused
  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    WidgetsBinding.instance.addPostFrameCallback((_) {
    _markMessagesAsRead();
    });
  }


  void _loadMessages() {
    if (_conversationId == null) return;

    _conversationSubscription = supabase
        .from('conversations')
        .stream(primaryKey: ['id'])
        .eq('id', _conversationId!)
        .listen((data) {
      if (data.isNotEmpty) {
        final conversation = data.first;
        final messages = List<Map<String, dynamic>>.from(
            conversation['messages'] ?? []);

        // Sort messages by timestamp
        messages.sort((a, b) {
          final aTime = DateTime.parse(a['timestamp'] as String);
          final bTime = DateTime.parse(b['timestamp'] as String);
          return aTime.compareTo(bTime);
        });

        setState(() {
          _messages.clear();
          _messages.addAll(messages);
        });
        // Mark new messages as read
        _markMessagesAsRead();
      }
    }, onError: (error) {
      print('Error in conversation stream: $error');
    });
  }

  @override
  void dispose() {
    _messageController.dispose();
    _conversationSubscription?.cancel();
    super.dispose();
  }

  Future<void> _sendMessage() async {
    if (_messageController.text
        .trim()
        .isEmpty || _conversationId == null) {
      return;
    }

    setState(() => _isSending = true);

    try {
      final user = supabase.auth.currentUser;
      if (user == null) return;

      // Create the new message locally first for instant feedback
      final newMessage = {
        'message': _messageController.text.trim(),
        'sender_id': user.id,
        'is_admin': false,
        'timestamp': DateTime.now().toIso8601String(),
      };

      // Update UI immediately
      setState(() {
        _messages.add(newMessage);
      });

      _messageController.clear();

      // Then send to Supabase
      await ConversationService.addMessage(
        conversationId: _conversationId!,
        senderId: user.id,
        message: newMessage['message'] as String,
        isAdmin: false,
      );
    } catch (e) {
      // If there's an error, remove the locally added message
      setState(() {
        _messages.removeLast();
      });

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Failed to send message: ${e.toString()}')),
      );
    } finally {
      setState(() => _isSending = false);
    }
  }

  Future<void> _clearConversation() async {
    if (_conversationId == null) return;

    try {
      // Delete the conversation from Supabase
      await supabase
          .from('conversations')
          .delete()
          .eq('id', _conversationId!);

      setState(() {
        _messages.clear();
        _conversationId = null;
      });

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Conversation cleared')),
      );
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error clearing conversation: ${e.toString()}')),
      );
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

      final time = DateTime.parse(timeString);
      final hour = time.hour > 12 ? time.hour - 12 : time.hour;
      final period = time.hour < 12 ? 'AM' : 'PM';
      return '$hour:${time.minute.toString().padLeft(2, '0')} $period';
    } catch (e) {
      return 'Unknown time';
    }
  }

  @override
  Widget build(BuildContext context) {
    final themeProvider = Provider.of<ThemeProvider>(context);
    final theme = Theme.of(context);
    final isDarkMode = themeProvider.isDarkMode;

    return Scaffold(
      backgroundColor: theme.colorScheme.surface,
      appBar: AppBar(
        backgroundColor: theme.appBarTheme.backgroundColor,
        foregroundColor: theme.appBarTheme.foregroundColor,
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              widget.propertyTitle,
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
        actions: [
          IconButton(
            icon: Icon(
                Icons.delete,
                color: theme.colorScheme.onSurface,
            ),
            onPressed: _clearConversation,
            tooltip: 'Clear conversation',
          ),
        ],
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
                          '${widget.propertyTitle} in ${widget.propertyLocation}',
                        style: TextStyle(
                          color: theme.colorScheme.onSurface,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                          'Price: ${widget.propertyPrice}',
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