import 'package:flutter/material.dart';
import 'package:houseriteapp/ContactSupportPage.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:intl/intl.dart';
import 'dart:convert';
import 'dart:async';
import 'package:http/http.dart' as http;

class MessagesPage extends StatefulWidget {
  const MessagesPage({super.key});

  @override
  State<MessagesPage> createState() => _MessagesPageState();
}

class _MessagesPageState extends State<MessagesPage> {
  final _secureStorage = const FlutterSecureStorage();
  bool _isRefreshing = false;
  List<Map<String, dynamic>> _conversations = [];
  final GlobalKey<RefreshIndicatorState> _refreshIndicatorKey =
      GlobalKey<RefreshIndicatorState>();
  Timer? _pollTimer;

  static const String apiUrl = 'https://houserite-app1-main-195491650631.europe-west4.run.app/api/v1';

  @override
  void initState() {
    super.initState();
    _checkAuth();
    _loadConversations();
    _startPolling();
  }

  void _startPolling() {
    _pollTimer = Timer.periodic(const Duration(seconds: 5), (_) {
      _loadConversations();
    });
  }

  @override
  void dispose() {
    _pollTimer?.cancel();
    super.dispose();
  }

  Future<void> _checkAuth() async {
    final token = await _secureStorage.read(key: 'auth_token');
    if (token == null && mounted) {
      Navigator.pushNamedAndRemoveUntil(context, '/', (route) => false);
    }
  }

  Future<void> _loadConversations() async {
    try {
      final token = await _secureStorage.read(key: 'auth_token');
      if (token == null) return;

      final response = await http.get(
        Uri.parse('$apiUrl/conversations'),
        headers: {
          'Authorization': 'Bearer $token',
          'Content-Type': 'application/json',
        },
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body) as List;
        setState(() {
          _conversations = data.cast<Map<String, dynamic>>();
        });
        
        // Debug logging
        print('📧 Loaded ${_conversations.length} conversations');
        for (var i = 0; i < _conversations.length && i < 3; i++) {
          final conv = _conversations[i];
          final unreadCount = conv['unread_count'] ?? 0;
          print('  - ${conv['property_title']}: $unreadCount unread messages');
        }
      }
    } catch (e) {
      print('Error loading conversations: $e');
    }
  }

  // Count unread admin messages for a conversation
  // Note: This function is no longer used as we now use the unread_count from the API response
  int _countUnreadAdminMessages(Map<String, dynamic> conversation) {
    final messages = List<Map<String, dynamic>>.from(conversation['messages'] ?? []);
    
    int unreadCount = 0;
    for (var message in messages) {
      final isAdmin = message['is_admin'];
      final isRead = message['is_read'];
      
      // Check if message is from admin
      bool fromAdmin = false;
      if (isAdmin is bool) {
        fromAdmin = isAdmin;
      } else if (isAdmin is String) {
        fromAdmin = isAdmin.toLowerCase() == 'true';
      } else if (isAdmin == true || isAdmin == 1) {
        fromAdmin = true;
      }
      
      // Check if message is unread
      bool unread = false;
      if (isRead == null || isRead == false) {
        unread = true;
      } else if (isRead is String) {
        unread = isRead.toLowerCase() != 'true';
      }
      
      if (fromAdmin && unread) {
        unreadCount++;
      }
    }
    
    return unreadCount;
  }

  Future<void> _handleManualRefresh() async {
    setState(() {
      _isRefreshing = true;
    });

    await _loadConversations();

    setState(() {
      _isRefreshing = false;
    });
  }

  Future<void> _handlePullToRefresh() async {
    setState(() {
      _isRefreshing = true;
    });

    await _loadConversations();

    setState(() {
      _isRefreshing = false;
    });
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

  @override
  Widget build(BuildContext context) {
    if (_conversations.isEmpty) {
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
        body: RefreshIndicator(
          key: _refreshIndicatorKey,
          onRefresh: _handlePullToRefresh,
          child: SingleChildScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            child: SizedBox(
              height: MediaQuery.of(context).size.height - 100,
              child: Center(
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
              ),
            ),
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
        actions: [
          IconButton(
            icon: _isRefreshing
                ? SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      valueColor:
                          AlwaysStoppedAnimation<Color>(Colors.grey[600]!),
                    ),
                  )
                : const Icon(Icons.refresh),
            onPressed: _isRefreshing ? null : _handleManualRefresh,
            tooltip: 'Refresh',
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: RefreshIndicator(
        key: _refreshIndicatorKey,
        onRefresh: _handlePullToRefresh,
        child: ListView.builder(
          physics: const AlwaysScrollableScrollPhysics(),
          itemCount: _conversations.length,
          itemBuilder: (context, index) {
            final conversation = _conversations[index];
            final lastMessageTime = DateTime.parse(
                conversation['last_message_time'] ?? DateTime.now().toIso8601String());
            final formattedTime = _formatTime(lastMessageTime);
            final unreadCount = conversation['unread_count'] ?? 0;
            final hasUnread = unreadCount > 0;

            return Card(
              margin: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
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
                  // Refresh conversations when returning from detail page
                  if (mounted) {
                    await _loadConversations();
                  }
                },
                leading: CircleAvatar(
                  backgroundColor: hasUnread ? Colors.blue[100] : Colors.grey[200],
                  child: Icon(
                    Icons.support_agent,
                    color: hasUnread ? Colors.blue[800] : Colors.grey[600],
                  ),
                ),
                title: Text(
                  conversation['property_title'] ?? 'Unknown Property',
                  style: TextStyle(
                    fontWeight: hasUnread ? FontWeight.bold : FontWeight.normal,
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
                        fontWeight: hasUnread ? FontWeight.bold : FontWeight.normal,
                      ),
                    ),
                    Text(
                      conversation['property_location'] ?? '',
                      style: TextStyle(
                        fontSize: 12,
                        color: Colors.grey[600],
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
                        fontWeight: hasUnread ? FontWeight.bold : FontWeight.normal,
                        color: hasUnread ? Colors.blue : Colors.grey,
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
