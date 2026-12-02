
import 'dart:convert';

import 'package:moneymind_ai/features/ai/screens/ai_chat_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';

class AiChatStorage {
  final bool isGuest;

AiChatStorage({this.isGuest = false});

String get _storageKey => isGuest
    ? 'moneymind_guest_ai_chat_history_v1'
    : 'moneymind_ai_chat_history_v1';

String get _conversationIdKey => isGuest
    ? 'moneymind_guest_ai_conversation_id_v1'
    : 'moneymind_ai_conversation_id_v1';
  // Save all chat messages locally.
  Future<void> saveMessages(List<ChatMessage> messages) async {
    final prefs = await SharedPreferences.getInstance();

    final encodedMessages = jsonEncode(
      messages.map((message) => message.toJson()).toList(),
    );

    await prefs.setString(_storageKey, encodedMessages);
  }

  // Load previously saved messages.
  Future<List<ChatMessage>> loadMessages() async {
    final prefs = await SharedPreferences.getInstance();
    final savedData = prefs.getString(_storageKey);

    if (savedData == null || savedData.isEmpty) {
      return [];
    }

    try {
      final decodedData = jsonDecode(savedData) as List<dynamic>;

      return decodedData.map((item) {
        return ChatMessage.fromJson(
          Map<String, dynamic>.from(item as Map),
        );
      }).toList();
    } catch (e) {
      return [];
    }
  }

  // Save the backend conversation ID locally.
  Future<void> saveConversationId(String conversationId) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_conversationIdKey, conversationId);
  }

  // Load the saved backend conversation ID.
  Future<String?> loadConversationId() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_conversationIdKey);
  }

  // Clear locally saved chat messages.
  Future<void> clearMessages() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_storageKey);
  }

  // Clear the saved backend conversation ID.
  Future<void> clearConversationId() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_conversationIdKey);
  }
}
