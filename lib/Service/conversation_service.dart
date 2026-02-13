import 'package:supabase_flutter/supabase_flutter.dart';

class ConversationService {
  static final supabase = Supabase.instance.client;

  static Future<String> createNewConversation({
    required String propertyId,
    required String propertyTitle,
    required String propertyPrice,
    required String propertyLocation,
    required String userId,
    required String userName,
    required String userEmail,
    required String initialMessage,
  }) async {
    try {
      // For general support conversations, use the provided propertyId directly
      // For property conversations, verify the property exists
      String finalPropertyTitle = propertyTitle;

      if (!propertyId.startsWith('general_support_')) {
        // This is a property-specific conversation, verify the property
        try {
          final property = await supabase
              .from('properties')
              .select('title')
              .eq('uid', propertyId)
              .single();

          finalPropertyTitle = property['title'] ?? propertyTitle;
        } catch (e) {
          print('Property not found, using provided title: $e');
        }
      }

      final conversationData = {
        'property_id': propertyId,
        'property_title': finalPropertyTitle,
        'property_price': propertyPrice,
        'property_location': propertyLocation,
        'user_id': userId,
        'user_name': userName,
        'user_email': userEmail,
        'last_message': initialMessage,
        'last_message_time': DateTime.now().toIso8601String(),
        'is_read': false,
        'messages': [
          {
            'message': initialMessage,
            'sender_id': userId,
            'is_admin': false,
            'is_read': false,
            'timestamp': DateTime.now().toIso8601String(),
          }
        ],
      };

      final response = await supabase
          .from('conversations')
          .insert(conversationData)
          .select()
          .single();

      return response['id'];
    } catch (e) {
      print('Error creating conversation: $e');
      rethrow;
    }
  }

  static Future<void> updateConversationTitles() async {
    try {
      // Get all conversations
      final conversations = await supabase
          .from('conversations')
          .select('id, property_id');

      for (final conversation in conversations) {
        final propertyId = conversation['property_id'];
        final conversationId = conversation['id'];

        // Get the correct property title
        final property = await supabase
            .from('properties')
            .select('title')
            .eq('uid', propertyId)
            .single();

        final propertyTitle = property['title'];

        // Update the conversation with correct title
        await supabase
            .from('conversations')
            .update({'property_title': propertyTitle})
            .eq('id', conversationId);
      }
    } catch (e) {
      print('Error updating conversation titles: $e');
    }
  }

  // Add a message to an existing conversation
  static Future<void> addMessage({
    required String conversationId,
    required String senderId,
    required String message,
    bool isAdmin = false,
  }) async {
    try {
      final conversation = await supabase
          .from('conversations')
          .select()
          .eq('id', conversationId)
          .single();

      final messages = List<Map<String, dynamic>>.from(conversation['messages'] ?? []);

      messages.add({
        'message': message,
        'sender_id': senderId,
        'is_admin': isAdmin,
        'is_read': false,
        'timestamp': DateTime.now().toIso8601String(),
      });

      await supabase
          .from('conversations')
          .update({
        'messages': messages,
        'last_message': message,
        'last_message_time': DateTime.now().toIso8601String(),
        'is_read': isAdmin, // Mark as read if admin is responding
      })
          .eq('id', conversationId);
    } catch (e) {
      print('Error adding message: $e');
      rethrow;
    }
  }

  // Add a method to mark specific messages as read
  // In ConversationService.dart - Update the markMessagesAsRead method
  static Future<void> markMessagesAsRead(String conversationId, List<int> messageIndices) async {
    try {
      final conversation = await supabase
          .from('conversations')
          .select()
          .eq('id', conversationId)
          .single();

      final messages = List<Map<String, dynamic>>.from(conversation['messages'] ?? []);

      for (final index in messageIndices) {
        if (index < messages.length) {
          messages[index]['is_read'] = true;
        }
      }

      // Check if all messages are now read
      final allMessagesRead = messages.every((msg) => msg['is_read'] == true);

      await supabase
          .from('conversations')
          .update({
        'messages': messages,
        'is_read': allMessagesRead, // Update conversation read status
      })
          .eq('id', conversationId);
    } catch (e) {
      print('Error marking messages as read: $e');
    }
  }

  // Mark conversation as read
  static Future<void> markAsRead(String conversationId) async {
    try {
      await supabase
          .from('conversations')
          .update({'is_read': true})
          .eq('id', conversationId);
    } catch (e) {
      print('Error marking as read: $e');
    }
  }

  // Get user conversations
  static Stream<List<Map<String, dynamic>>> getUserConversations(String userId) {
    return supabase
        .from('conversations')
        .stream(primaryKey: ['id'])
        .eq('user_id', userId)
        .order('last_message_time', ascending: false);
  }
}

