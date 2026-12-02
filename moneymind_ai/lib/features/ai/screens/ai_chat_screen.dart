import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_markdown/flutter_markdown.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/legacy.dart';
import 'package:moneymind_ai/features/ai/ai_chat_storage.dart';
import 'package:moneymind_ai/features/ai/ai_coach_api.dart';
import 'package:intl/intl.dart';
import 'package:moneymind_ai/features/ai/widgets/chat_history_drawer.dart';
import 'package:moneymind_ai/features/auth/auth_provider.dart';

const _background = Color(0xFF101411);
const _surface = Color(0xFF1A201B);
const _accent = Color(0xFF9BE564);
const _muted = Color(0xFF9AA69B);
const _border = Color(0xFF303B32);


class ChatMessage {
  final String text;
  final bool isUser;
  final DateTime timestamp;

  ChatMessage({
    required this.text,
    required this.isUser,
    DateTime? timestamp,
  }) : timestamp = timestamp ?? DateTime.now();

  Map<String, dynamic> toJson() => {
        'text': text,
        'isUser': isUser,
        'timestamp': timestamp.toIso8601String(),
      };

  factory ChatMessage.fromJson(Map<String, dynamic> json) {
    return ChatMessage(
      text: json['text'] as String,
      isUser: json['isUser'] as bool,
      timestamp: json['timestamp'] != null
          ? DateTime.parse(json['timestamp'] as String)
          : DateTime.now(),
    );
  }
}


final aiChatMessagesProvider = StateProvider<List<ChatMessage>>((ref) => []);
final aiChatLoadingProvider = StateProvider<bool>((ref) => false);
final aiChatStorageProvider = Provider<AiChatStorage>((ref) {
  final isGuest = ref.watch(guestModeProvider);
  return AiChatStorage(isGuest: isGuest);
});

class AiChatScreen extends ConsumerStatefulWidget {
  const AiChatScreen({super.key});

  @override
  ConsumerState<AiChatScreen> createState() => _AiChatScreenState();
}

class _AiChatScreenState extends ConsumerState<AiChatScreen> {
  final TextEditingController _controller = TextEditingController();
  final ScrollController _scrollController = ScrollController();
bool get _isGuest => ref.read(guestModeProvider);
  String? _lastFailedQuestion;
  String? _conversationId;
  List<Map<String, dynamic>> _conversations = [];
  bool _isLoadingConversations = false;

  @override
  void initState() {
    super.initState();
    _loadChatHistory();
    _loadConversations();
  }

  @override
  void dispose() {
    _controller.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  Future<void> _loadConversations() async {
   if (_isGuest) {
    if (mounted) {
      setState(() {
        _conversations = [];
        _isLoadingConversations = false;
      });
    }
    return;
  }

  if (_isLoadingConversations) return;
  if (mounted) setState(() => _isLoadingConversations = true);
    try {
      final conversations =
          await ref.read(aiCoachApiProvider).getConversations();
      if (!mounted) return;
      setState(() => _conversations = conversations);
    } catch (e) {
      debugPrint('Failed to load conversations: $e');
    } finally {
      if (mounted) setState(() => _isLoadingConversations = false);
    }
  }

  Future<void> _loadChatHistory() async {
      // Prevent messages from another account or mode from appearing.

    ref.read(aiChatMessagesProvider.notifier).state = [];
    try {
      final storage = ref.read(aiChatStorageProvider);
      final results = await Future.wait([
        storage.loadMessages(),
        storage.loadConversationId(),
      ]);
      if (!mounted) return;
      ref.read(aiChatMessagesProvider.notifier).state =
          results[0] as List<ChatMessage>;
      _conversationId = results[1] as String?;
      _scrollToBottom();
    } catch (e) {
      debugPrint('Failed to load chat history: $e');
    }
  }

  Future<String> _getOrCreateConversationId() async {
    if (_conversationId != null && _conversationId!.isNotEmpty) {
      return _conversationId!;
    }

    final conversation =
        await ref.read(aiCoachApiProvider).createConversation();
    final id =
        (conversation['id'] ?? conversation['conversation_id'])?.toString();

    if (id == null || id.isEmpty) {
      throw Exception('The backend did not return a conversation ID.');
    }

    await ref.read(aiChatStorageProvider).saveConversationId(id);
    _conversationId = id;
    return id;
  }

  Future<void> _saveChatHistory() async {
    try {
      await ref
          .read(aiChatStorageProvider)
          .saveMessages(ref.read(aiChatMessagesProvider));
    } catch (e) {
      debugPrint('Failed to save chat history: $e');
    }
  }
  List<Map<String, String>> _buildGuestHistory(String question) {
  final messages = ref.read(aiChatMessagesProvider);

  // Find the latest occurrence of the current question.
  final questionIndex = messages.lastIndexWhere(
    (message) => message.isUser && message.text == question,
  );

  // Only send messages before the current question.
  final previousMessages = questionIndex >= 0
      ? messages.sublist(0, questionIndex)
      : messages;

  // Keep only the latest 10 messages.
  final recentMessages = previousMessages.length > 10
      ? previousMessages.sublist(previousMessages.length - 10)
      : previousMessages;

  return recentMessages.map((message) {
    return {
      'role': message.isUser ? 'user' : 'assistant',
      'content': message.text,
    };
  }).toList();
}

  Future<void> _sendMessage({String? retryQuestion}) async {
    final isRetry = retryQuestion != null;
    final question = (retryQuestion ?? _controller.text).trim();

    if (question.isEmpty || ref.read(aiChatLoadingProvider)) return;

    if (!isRetry) {
      _controller.clear();
      FocusScope.of(context).unfocus();
      ref.read(aiChatMessagesProvider.notifier).update(
            (messages) => [
              ...messages,
              ChatMessage(text: question, isUser: true),
            ],
          );
      await _saveChatHistory();
    }

    ref.read(aiChatLoadingProvider.notifier).state = true;
    _scrollToBottom();

    try {
      final Map<String, dynamic> response;

if (_isGuest) {
  response = await ref.read(aiCoachApiProvider).sendGuestMessage(
        question: question,
        history: _buildGuestHistory(question),
      );
} else {
  final conversationId = await _getOrCreateConversationId();

  response = await ref
      .read(aiCoachApiProvider)
      .sendMessageWithHistory(
        question: question,
        conversationId: conversationId,
      );
}
      final answer = response['answer']?.toString();
      if (answer == null) {
        throw Exception('The AI response did not contain an answer.');
      }
      if (!mounted) return;

      _lastFailedQuestion = null;
      ref.read(aiChatMessagesProvider.notifier).update(
            (messages) => [
              ...messages,
              ChatMessage(text: answer, isUser: false),
            ],
          );
      await _saveChatHistory();
     if (!_isGuest) {
  await _loadConversations();
}
    } on DioException catch (e) {
      debugPrint('AI chat request failed: ${e.requestOptions.uri}');
      debugPrint('Error type: ${e.type}; status: ${e.response?.statusCode}');
      debugPrint('Response body: ${e.response?.data}');
      if (!mounted) return;

      _lastFailedQuestion = question;
      final statusCode = e.response?.statusCode;
      final String errorMessage;

      if (statusCode == 503) {
        errorMessage =
            'MoneyMind AI is temporarily busy. Please try again in a moment.';
      } else if (statusCode == 429) {
        errorMessage =
            'The AI service has reached its usage limit. Please try again later.';
      } else if (statusCode == 502 || statusCode == 504) {
        errorMessage =
            'MoneyMind AI could not generate a response. Please try again shortly.';
      } else if (e.type == DioExceptionType.connectionTimeout ||
          e.type == DioExceptionType.receiveTimeout ||
          e.type == DioExceptionType.sendTimeout) {
        errorMessage = 'The request took too long. Please try again.';
      } else if (e.type == DioExceptionType.connectionError) {
        errorMessage =
            'Unable to connect to MoneyMind AI. Check that the backend is running.';
      } else {
        errorMessage =
            'Something went wrong with MoneyMind AI. Please try again.';
      }

      ref.read(aiChatMessagesProvider.notifier).update(
            (messages) => [
              ...messages,
              ChatMessage(text: errorMessage, isUser: false),
            ],
          );
      await _saveChatHistory();
    } catch (e, stackTrace) {
      debugPrint('Unexpected AI chat error: $e\n$stackTrace');
      if (!mounted) return;

      _lastFailedQuestion = question;
      ref.read(aiChatMessagesProvider.notifier).update(
            (messages) => [
              ...messages,
               ChatMessage(
                text: 'Something went wrong. Please try again.',
                isUser: false,
              ),
            ],
          );
      await _saveChatHistory();
    } finally {
      if (mounted) {
        ref.read(aiChatLoadingProvider.notifier).state = false;
        _scrollToBottom();
      }
    }
  }

  Future<void> _clearChatHistory() async {
    final shouldClear = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: _surface,
        title: const Text('Clear chat history?'),
        content: const Text(
          'This will permanently delete your saved AI Coach conversation.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Clear chat'),
          ),
        ],
      ),
    );

    if (shouldClear != true || !mounted) return;

    try {
     if (!_isGuest) {
  final conversationId = _conversationId;

  if (conversationId != null && conversationId.isNotEmpty) {
    await ref.read(aiCoachApiProvider).deleteConversation(conversationId);
  }
}
      await ref.read(aiChatStorageProvider).clearMessages();
      await ref.read(aiChatStorageProvider).clearConversationId();
      if (!mounted) return;

      setState(() {
        _conversationId = null;
        _lastFailedQuestion = null;
      });
      ref.read(aiChatMessagesProvider.notifier).state = [];
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Chat history cleared.')),
      );
      await _loadConversations();
    } catch (e) {
      debugPrint('Failed to clear chat history: $e');
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Could not clear chat history.')),
      );
    }
  }

  Future<void> _startNewChat() async {
    try {
      await ref.read(aiChatStorageProvider).clearMessages();
      await ref.read(aiChatStorageProvider).clearConversationId();
      if (!mounted) return;

      setState(() {
        _conversationId = null;
        _lastFailedQuestion = null;
      });
      ref.read(aiChatMessagesProvider.notifier).state = [];
      _controller.clear();
      FocusScope.of(context).unfocus();
      _scrollToBottom();
    } catch (e) {
      debugPrint('Failed to start a new chat: $e');
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Could not start a new chat.')),
      );
    }
  }

  void _retryLastMessage() {
    final question = _lastFailedQuestion;
    if (question == null || question.isEmpty) return;
    _sendMessage(retryQuestion: question);
  }

  Future<void> _openConversation(String conversationId) async {
    if (_isGuest) return;
    if (ref.read(aiChatLoadingProvider)) return;
    ref.read(aiChatLoadingProvider.notifier).state = true;

    try {
      final conversation =
          await ref.read(aiCoachApiProvider).getConversation(conversationId);
      final rawMessages = conversation['messages'] as List? ?? [];
      final messages = rawMessages.map((item) {
        final message = Map<String, dynamic>.from(item as Map);
        return ChatMessage(
          text: message['content']?.toString() ?? '',
          isUser: message['role'] == 'user',
        );
      }).toList();

      await ref.read(aiChatStorageProvider).saveMessages(messages);
      await ref
          .read(aiChatStorageProvider)
          .saveConversationId(conversationId);
      if (!mounted) return;

      setState(() {
        _conversationId = conversationId;
        _lastFailedQuestion = null;
      });
      ref.read(aiChatMessagesProvider.notifier).state = messages;
      _controller.clear();
      _scrollToBottom();
    } catch (e) {
      debugPrint('Failed to open conversation: $e');
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Could not open this conversation. Please try again.'),
        ),
      );
    } finally {
      if (mounted) {
        ref.read(aiChatLoadingProvider.notifier).state = false;
      }
    }
  }

  Future<void> _deleteConversation(String conversationId) async {
    if (_isGuest) return;
    try {
      await ref.read(aiCoachApiProvider).deleteConversation(conversationId);
      if (!mounted) return;

      if (_conversationId == conversationId) {
        await ref.read(aiChatStorageProvider).clearMessages();
        await ref.read(aiChatStorageProvider).clearConversationId();
        if (!mounted) return;
        setState(() {
          _conversationId = null;
          _lastFailedQuestion = null;
        });
        ref.read(aiChatMessagesProvider.notifier).state = [];
        _controller.clear();
      }

      await _loadConversations();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Conversation deleted.')),
      );
    } catch (e) {
      debugPrint('Failed to delete conversation: $e');
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Could not delete this conversation.')),
      );
    }
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollController.hasClients) {
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 250),
          curve: Curves.easeOut,
        );
      }
    });
  }

  void _suggestion(String question) {
    if (ref.read(aiChatLoadingProvider)) return;
    _controller.text = question;
    _sendMessage();
  }

  @override
  Widget build(BuildContext context) {
    final messages = ref.watch(aiChatMessagesProvider);
    final isLoading = ref.watch(aiChatLoadingProvider);

    return Scaffold(
      resizeToAvoidBottomInset: true,
      backgroundColor: _background,
      drawer: ChatHistoryDrawer(
        conversations: _conversations,
        activeConversationId: _conversationId,
        isLoading: _isLoadingConversations,
        onNewChat: () async {
          await _startNewChat();
          await _loadConversations();
        },
        onSelectConversation: _openConversation,
        onDeleteConversation: _deleteConversation,
      ),
      appBar: AppBar(
        leading: Builder(
          builder: (context) => IconButton(
            tooltip: 'Chat history',
            icon: const Icon(Icons.menu_rounded),
            onPressed: () => Scaffold.of(context).openDrawer(),
          ),
        ),
        titleSpacing: 4,
        title: const Row(
          children: [
            CircleAvatar(
              radius: 21,
              backgroundColor: _accent,
              child: Icon(
                Icons.auto_awesome_rounded,
                color: _background,
                size: 21,
              ),
            ),
            SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    'MoneyMind Coach',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                      letterSpacing: -0.3,
                    ),
                  ),
                  SizedBox(height: 3),
                  Row(
                    children: [
                      CircleAvatar(radius: 3, backgroundColor: _accent),
                      SizedBox(width: 6),
                      Flexible(
                        child: Text(
                          'Your personal AI assistant',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 11,
                            color: _muted,
                            fontWeight: FontWeight.w400,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
        actions: [
          IconButton(
            tooltip: 'New chat',
            icon: const Icon(Icons.add_comment_outlined),
            onPressed: _startNewChat,
          ),
          IconButton(
            tooltip: 'Clear chat history',
            icon: const Icon(Icons.delete_outline_rounded),
            onPressed: _clearChatHistory,
          ),
          const SizedBox(width: 4),
        ],
        backgroundColor: _background,
        foregroundColor: Colors.white,
        elevation: 0,
        scrolledUnderElevation: 0,
        surfaceTintColor: Colors.transparent,
        bottom: const PreferredSize(
          preferredSize: Size.fromHeight(1),
          child: Divider(height: 1, thickness: 1, color: Color(0xFF252D26)),
        ),
      ),
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: messages.isEmpty
                  ? _buildWelcome()
                  : ListView.builder(
                      controller: _scrollController,
                      keyboardDismissBehavior:
                          ScrollViewKeyboardDismissBehavior.onDrag,
                      padding: const EdgeInsets.fromLTRB(16, 18, 16, 20),
                      itemCount: messages.length + (isLoading ? 1 : 0),
                      itemBuilder: (context, index) {
                        if (index == messages.length && isLoading) {
                          return const _TypingIndicator();
                        }

                        final message = messages[index];
                        return Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            _MessageBubble(message: message),
                            if (!message.isUser &&
                                index == messages.length - 1 &&
                                _lastFailedQuestion != null &&
                                !isLoading)
                              Padding(
                                padding: const EdgeInsets.only(
                                  left: 8,
                                  top: 4,
                                  bottom: 12,
                                ),
                                child: TextButton.icon(
                                  onPressed: _retryLastMessage,
                                  icon: const Icon(Icons.refresh, size: 18),
                                  label: const Text('Retry'),
                                ),
                              ),
                          ],
                        );
                      },
                    ),
            ),
            _buildInput(isLoading),
          ],
        ),
      ),
    );
  }

  Widget _buildWelcome() {
    return SingleChildScrollView(
      keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
      padding: const EdgeInsets.fromLTRB(20, 28, 20, 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 58,
            height: 58,
            decoration: BoxDecoration(
              color: _accent.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: _accent.withValues(alpha: 0.25)),
            ),
            child: const Icon(
              Icons.auto_awesome_rounded,
              color: _accent,
              size: 28,
            ),
          ),
          const SizedBox(height: 24),
          const Text(
            'Your money,\nyour next move.',
            style: TextStyle(
              color: Colors.white,
              fontSize: 30,
              fontWeight: FontWeight.w700,
              height: 1.18,
              letterSpacing: -0.8,
            ),
          ),
          const SizedBox(height: 12),
          const Text(
            'Your personal AI finance coach is ready to help you '
            'build better habits, understand your spending, and '
            'make confident financial decisions.',
            style: TextStyle(color: _muted, fontSize: 14, height: 1.7),
          ),
          const SizedBox(height: 28),
          const Text(
            'WHAT CAN WE WORK ON?',
            style: TextStyle(
              color: _muted,
              fontSize: 11,
              fontWeight: FontWeight.w700,
              letterSpacing: 1.5,
            ),
          ),
          const SizedBox(height: 14),
          _buildSuggestion('Analyze my monthly spending', Icons.insights_rounded),
          const SizedBox(height: 12),
          _buildSuggestion(
            'Help me create a monthly budget',
            Icons.account_balance_wallet_rounded,
          ),
          const SizedBox(height: 12),
          _buildSuggestion('How can I save more money?', Icons.savings_rounded),
          const SizedBox(height: 8),
        ],
      ),
    );
  }

  Widget _buildSuggestion(String title, IconData icon) {
    return Material(
      color: Colors.transparent,
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
        onTap: () => _suggestion(title),
        borderRadius: BorderRadius.circular(18),
        child: Ink(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: _surface,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: _border),
          ),
          child: Row(
            children: [
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  color: _accent.withValues(alpha: 0.10),
                  borderRadius: BorderRadius.circular(13),
                ),
                child: Icon(icon, color: _accent, size: 21),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Text(
                  title,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 14,
                    fontWeight: FontWeight.w500,
                    height: 1.4,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              const Icon(Icons.arrow_forward_rounded, color: _muted, size: 18),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildInput(bool isLoading) {
    return Container(
      padding: const EdgeInsets.fromLTRB(14, 10, 14, 10),
      decoration: const BoxDecoration(
        color: _background,
        border: Border(top: BorderSide(color: Color(0xFF252D26))),
      ),
      child: SafeArea(
        top: false,
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Expanded(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxHeight: 140),
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: _surface,
                    borderRadius: BorderRadius.circular(24),
                    border: Border.all(color: _border),
                  ),
                  child: TextField(
                    controller: _controller,
                    enabled: !isLoading,
                    minLines: 1,
                    maxLines: 5,
                    keyboardType: TextInputType.multiline,
                    textInputAction: TextInputAction.newline,
                    textCapitalization: TextCapitalization.sentences,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 14,
                      height: 1.45,
                    ),
                    decoration: const InputDecoration(
                      hintText: 'Ask your MoneyMind coach...',
                      hintStyle: TextStyle(color: _muted, fontSize: 13),
                      contentPadding: EdgeInsets.symmetric(
                        horizontal: 18,
                        vertical: 14,
                      ),
                      border: InputBorder.none,
                      enabledBorder: InputBorder.none,
                      focusedBorder: InputBorder.none,
                      disabledBorder: InputBorder.none,
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(width: 10),
            Padding(
              padding: const EdgeInsets.only(bottom: 1),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 180),
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color: isLoading ? _surface : _accent,
                  shape: BoxShape.circle,
                  boxShadow: isLoading
                      ? null
                      : [
                          BoxShadow(
                            color: _accent.withValues(alpha: 0.15),
                            blurRadius: 12,
                            offset: const Offset(0, 3),
                          ),
                        ],
                ),
                child: IconButton(
                  tooltip: isLoading ? 'Sending message' : 'Send message',
                  onPressed: isLoading ? null : _sendMessage,
                  color: _background,
                  disabledColor: _muted,
                  icon: const Icon(Icons.arrow_upward_rounded, size: 23),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _MessageBubble extends StatelessWidget {
  final ChatMessage message;

  const _MessageBubble({required this.message});

  @override
  Widget build(BuildContext context) {
    String _formatTimestamp(DateTime timestamp) {
  return DateFormat('h:mm a').format(timestamp);
}
    final isUser = message.isUser;

   
return Align(
  alignment: isUser
      ? Alignment.centerRight
      : Alignment.centerLeft,
  child: Container(
    constraints: BoxConstraints(
      maxWidth: MediaQuery.sizeOf(context).width * 0.82,
    ),
    margin: EdgeInsets.only(
      left: isUser ? 44 : 0,
      right: isUser ? 0 : 24,
      bottom: 18,
    ),
    padding: const EdgeInsets.symmetric(
      horizontal: 16,
      vertical: 13,
    ),
    decoration: BoxDecoration(
      color: isUser ? _accent : const Color(0xFF1D251F),
      borderRadius: BorderRadius.only(
        topLeft: const Radius.circular(20),
        topRight: const Radius.circular(20),
        bottomLeft: Radius.circular(isUser ? 20 : 6),
        bottomRight: Radius.circular(isUser ? 6 : 20),
      ),
      border: isUser
          ? null
          : Border.all(color: _border, width: 0.8),
      boxShadow: isUser
          ? [
              BoxShadow(
                color: _accent.withValues(alpha: 0.08),
                blurRadius: 12,
                offset: const Offset(0, 3),
              ),
            ]
          : null,
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        if (isUser)
          Text(
            message.text,
            style: const TextStyle(
              color: _background,
              fontSize: 14,
              height: 1.55,
            ),
          )
        else ...[
          MarkdownBody(
            data: message.text,
            selectable: true,
            styleSheet: MarkdownStyleSheet(
              p: const TextStyle(
                color: Colors.white,
                fontSize: 14,
                height: 1.6,
              ),
              h1: const TextStyle(
                color: _accent,
                fontSize: 20,
                fontWeight: FontWeight.bold,
              ),
              h2: const TextStyle(
                color: _accent,
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
              h3: const TextStyle(
                color: _accent,
                fontSize: 16,
                fontWeight: FontWeight.w600,
              ),
              listBullet: const TextStyle(color: _accent),
              strong: const TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.bold,
              ),
              em: const TextStyle(
                color: Color(0xFFD5E4D4),
                fontStyle: FontStyle.italic,
              ),
              code: const TextStyle(
                color: _accent,
                fontSize: 13,
              ),
              codeblockDecoration: BoxDecoration(
                color: _background,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: _border),
              ),
              blockquote: const TextStyle(
                color: Color(0xFFB8C5B8),
                height: 1.5,
              ),
              blockquoteDecoration: const BoxDecoration(
                border: Border(
                  left: BorderSide(color: _accent, width: 3),
                ),
              ),
            ),
          ),
          const SizedBox(height: 6),
          const SizedBox(height: 4),
Align(
  alignment: Alignment.centerRight,
  child: Row(
    mainAxisAlignment: MainAxisAlignment.end,
    children: [
      Text(
        _formatTimestamp(message.timestamp),
        style: TextStyle(
          color: isUser
              ? const Color(0xFF344332)
              : const Color(0xFF9AA69B),
          fontSize: 10,
          height: 1.2,
        ),
      ),
      IconButton(
        tooltip: 'Copy response',
        visualDensity: VisualDensity.compact,
        constraints: const BoxConstraints(
          minWidth: 36,
          minHeight: 36,
        ),
        icon: const Icon(
          Icons.copy_rounded,
          size: 17,
          color: Color(0xFF9AA69B),
        ),
        onPressed: () {
          Clipboard.setData(
            ClipboardData(text: message.text),
          );
          ScaffoldMessenger.of(context)
            ..hideCurrentSnackBar()
            ..showSnackBar(
              const SnackBar(
                content: Text('Response copied'),
                duration: Duration(seconds: 1),
              ),
            );
        },
      ),
    ],
  ),
),
          
        ],
      ],
    ),
  ),
);
}
}

class _TypingIndicator extends StatelessWidget {
  const _TypingIndicator();

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(0, 8, 16, 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 34,
            height: 34,
            decoration: BoxDecoration(
              color: const Color(0xFF252D26),
              borderRadius: BorderRadius.circular(12),
            ),
            child: const Icon(Icons.auto_awesome_rounded, color: _accent, size: 18),
          ),
          const SizedBox(width: 10),
          Flexible(
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              decoration: BoxDecoration(
                color: _surface,
                border: Border.all(color: _border),
                borderRadius: const BorderRadius.only(
                  topLeft: Radius.circular(5),
                  topRight: Radius.circular(18),
                  bottomLeft: Radius.circular(18),
                  bottomRight: Radius.circular(18),
                ),
              ),
              child: const Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  SizedBox(
                    width: 14,
                    height: 14,
                    child: CircularProgressIndicator(strokeWidth: 2, color: _accent),
                  ),
                  SizedBox(width: 10),
                  Text(
                    'MoneyMind is thinking...',
                    style: TextStyle(color: _muted, fontSize: 13, height: 1.4),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
