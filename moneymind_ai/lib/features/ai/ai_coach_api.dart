
import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:moneymind_ai/core/network/api_client.dart';

final aiCoachApiProvider = Provider<AiCoachApi>((ref) {
  return AiCoachApi(ref.watch(dioProvider));
});

class AiCoachApi {
  AiCoachApi(this._dio);

  final Dio _dio;

  /// Fetch AI-generated financial analysis.
  Future<String> getAnalysis() async {
    final response = await _dio.get('/ai/analysis');
    return response.data['analysis'] as String;
  }

  /// Legacy standalone chat request.
  /// Kept for compatibility with existing code.
  Future<String> askQuestion(String question) async {
    final response = await _dio.post(
      '/ai/chat',
      data: {'question': question},
    );

    return response.data['answer'] as String;
  }

  /// Create a new conversation in the backend.
  Future<Map<String, dynamic>> createConversation({
    String title = 'New Chat',
  }) async {
    final response = await _dio.post(
      '/chat/conversations',
      data: {'title': title},
    );

    return Map<String, dynamic>.from(response.data as Map);
  }

  /// Fetch all backend conversations.
  
  /// Fetch all conversations, newest activity first.
  Future<List<Map<String, dynamic>>> getConversations() async {
    final response = await _dio.get('/chat/conversations');

    final conversations = (response.data as List)
        .map((item) => Map<String, dynamic>.from(item as Map))
        .toList();

    conversations.sort((a, b) {
      final aDate =
          DateTime.tryParse(a['updated_at']?.toString() ?? '') ??
          DateTime.fromMillisecondsSinceEpoch(0);

      final bDate =
          DateTime.tryParse(b['updated_at']?.toString() ?? '') ??
          DateTime.fromMillisecondsSinceEpoch(0);

      return bDate.compareTo(aDate);
    });

    return conversations;
  }


  /// Fetch a conversation and its messages.
  Future<Map<String, dynamic>> getConversation(
    String conversationId,
  ) async {
    final response = await _dio.get(
      '/chat/conversations/$conversationId',
    );

    return Map<String, dynamic>.from(response.data as Map);
  }

  /// Send a message linked to a backend conversation.
  Future<Map<String, dynamic>> sendMessageWithHistory({
    required String question,
    required String conversationId,
  }) async {
    final response = await _dio.post(
      '/ai/chat',
      data: {
        'question': question,
        'conversation_id': conversationId,
      },
    );

    return Map<String, dynamic>.from(response.data as Map);
  }
/// Send a message using the guest AI endpoint.
Future<Map<String, dynamic>> sendGuestMessage({
  required String question,
  required List<Map<String, String>> history,
}) async {
  final response = await _dio.post(
    '/ai/guest-chat',
    data: {
      'question': question,
      'history': history,
    },
  );

  return Map<String, dynamic>.from(response.data as Map);
}
  

  /// Delete a backend conversation.
  Future<void> deleteConversation(String conversationId) async {
    await _dio.delete('/chat/conversations/$conversationId');
  }
}
