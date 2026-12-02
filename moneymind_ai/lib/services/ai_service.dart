
import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:moneymind_ai/core/network/api_client.dart';

final aiServiceProvider = Provider<AiService>((ref) {
  return AiService(ref.read(dioProvider));
});

class AiService {
  final Dio _dio;

  AiService(this._dio);

  // Existing financial analysis feature.
  Future<String> getFinancialAnalysis() async {
    try {
      final response = await _dio.get('/ai/analysis');
      final data = response.data;

      if (data is Map) {
        return (data['analysis'] ??
                data['answer'] ??
                data['message'] ??
                data.toString())
            .toString();
      }

      return data.toString();
    } on DioException catch (e) {
      throw Exception(_errorMessage(e));
    }
  }

  // Create a new backend conversation.
  Future<Map<String, dynamic>> createConversation({
    String title = 'New Chat',
  }) async {
    try {
      final response = await _dio.post(
        '/chat/conversations',
        data: {'title': title},
      );

      return Map<String, dynamic>.from(response.data as Map);
    } on DioException catch (e) {
      throw Exception(_errorMessage(e));
    }
  }

  // List all saved backend conversations.
  Future<List<Map<String, dynamic>>> getConversations() async {
    try {
      final response = await _dio.get('/chat/conversations');
      final data = response.data as List;

      return data
          .map((item) => Map<String, dynamic>.from(item as Map))
          .toList();
    } on DioException catch (e) {
      throw Exception(_errorMessage(e));
    }
  }

  // Load one conversation, including its saved messages.
  Future<Map<String, dynamic>> getConversation(
    String conversationId,
  ) async {
    try {
      final response = await _dio.get(
        '/chat/conversations/$conversationId',
      );

      return Map<String, dynamic>.from(response.data as Map);
    } on DioException catch (e) {
      throw Exception(_errorMessage(e));
    }
  }

  // Send a question and associate it with a backend conversation.
  // The backend saves both the user question and AI reply.
  Future<Map<String, dynamic>> sendMessageWithHistory({
    required String question,
    required String conversationId,
  }) async {
    try {
      final response = await _dio.post(
        '/ai/chat',
        data: {
          'question': question,
          'conversation_id': conversationId,
        },
      );

      return Map<String, dynamic>.from(response.data as Map);
    } on DioException catch (e) {
      throw Exception(_errorMessage(e));
    }
  }

  // Keep the original method for existing callers.
  Future<String> sendMessage(String question) async {
    try {
      final response = await _dio.post(
        '/ai/chat',
        data: {'question': question},
      );

      final data = response.data;

      if (data is Map) {
        return (data['answer'] ??
                data['response'] ??
                data['message'] ??
                data['analysis'] ??
                data.toString())
            .toString();
      }

      return data.toString();
    } on DioException catch (e) {
      throw Exception(_errorMessage(e));
    }
  }

  // Delete a saved conversation and its messages.
  Future<void> deleteConversation(String conversationId) async {
    try {
      await _dio.delete('/chat/conversations/$conversationId');
    } on DioException catch (e) {
      throw Exception(_errorMessage(e));
    }
  }

  String _errorMessage(DioException e) {
    final statusCode = e.response?.statusCode;
    final body = e.response?.data;

    if (statusCode != null) {
      return 'AI request failed ($statusCode): $body';
    }

    return e.message ??
        'Could not connect to the MoneyMind backend.';
  }
}
