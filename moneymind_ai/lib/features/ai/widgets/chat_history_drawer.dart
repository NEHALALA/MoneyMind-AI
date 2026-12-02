import 'package:flutter/material.dart';

const _drawerBackground = Color(0xFF151A16);
const _drawerSurface = Color(0xFF1A201B);
const _drawerAccent = Color(0xFF9BE564);
const _drawerMuted = Color(0xFF9AA69B);

class ChatHistoryDrawer extends StatelessWidget {
  const ChatHistoryDrawer({
    super.key,
    required this.conversations,
    required this.activeConversationId,
    required this.isLoading,
    required this.onNewChat,
    required this.onSelectConversation,
    required this.onDeleteConversation,
  });

  final List<Map<String, dynamic>> conversations;
  final String? activeConversationId;
  final bool isLoading;
  final VoidCallback onNewChat;
  final ValueChanged<String> onSelectConversation;
  final ValueChanged<String> onDeleteConversation;

  @override
  Widget build(BuildContext context) {
    return Drawer(
      backgroundColor: _drawerBackground,
      width: MediaQuery.sizeOf(context).width * 0.82,
      child: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(18, 20, 12, 18),
              child: Row(
                children: [
                  Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      color: _drawerAccent.withValues(alpha: 0.13),
                      borderRadius: BorderRadius.circular(13),
                    ),
                    child: const Icon(
                      Icons.auto_awesome_rounded,
                      color: _drawerAccent,
                    ),
                  ),
                  const SizedBox(width: 12),
                  const Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'MoneyMind AI',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 17,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        SizedBox(height: 3),
                        Text(
                          'Your financial companion',
                          style: TextStyle(color: _drawerMuted, fontSize: 12),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    tooltip: 'Close menu',
                    onPressed: () => Navigator.pop(context),
                    icon: const Icon(Icons.close_rounded, color: _drawerMuted),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14),
              child: FilledButton.icon(
                onPressed: () {
                  Navigator.pop(context);
                  onNewChat();
                },
                icon: const Icon(Icons.add_rounded),
                label: const Text('New chat'),
                style: FilledButton.styleFrom(
                  backgroundColor: _drawerAccent,
                  foregroundColor: const Color(0xFF101411),
                  minimumSize: const Size.fromHeight(48),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
              ),
            ),
            const Padding(
              padding: EdgeInsets.fromLTRB(20, 25, 20, 10),
              child: Text(
                'YOUR CONVERSATIONS',
                style: TextStyle(
                  color: _drawerMuted,
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 1.1,
                ),
              ),
            ),
            Expanded(
              child: isLoading && conversations.isEmpty
                  ? const Center(
                      child: CircularProgressIndicator(color: _drawerAccent),
                    )
                  : conversations.isEmpty
    ? Center(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 28),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 64,
                height: 64,
                decoration: BoxDecoration(
                  color: _drawerAccent.withValues(alpha: 0.10),
                  borderRadius: BorderRadius.circular(22),
                  border: Border.all(
                    color: _drawerAccent.withValues(alpha: 0.18),
                  ),
                ),
                child: const Icon(
                  Icons.forum_outlined,
                  color: _drawerAccent,
                  size: 29,
                ),
              ),
              const SizedBox(height: 18),
              const Text(
                'Your story starts here',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 15,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 8),
              const Text(
                'Start a conversation with your AI finance coach. '
                'Your saved chats will appear here.',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: _drawerMuted,
                  fontSize: 12,
                  height: 1.6,
                ),
              ),
              const SizedBox(height: 18),
              TextButton.icon(
                onPressed: () {
                  Navigator.pop(context);
                  onNewChat();
                },
                icon: const Icon(Icons.add_rounded, size: 18),
                label: const Text('Start a new chat'),
                style: TextButton.styleFrom(
                  foregroundColor: _drawerAccent,
                ),
              ),
            ],
          ),
        ),
      )
                  : ListView(
                      padding: const EdgeInsets.symmetric(horizontal: 10),
                      children: [
                        for (final groupName in const [
                          'Today',
                          'Yesterday',
                          'Previous 7 Days',
                          'Older',
                        ])
                          if (conversations.any(
                            (conversation) =>
                                _dateGroupFor(conversation) == groupName,
                          )) ...[
                            Padding(
                              padding: const EdgeInsets.fromLTRB(10, 16, 10, 9),
                              child: Text(
                                groupName.toUpperCase(),
                                style: const TextStyle(
                                  color: _drawerMuted,
                                  fontSize: 10,
                                  fontWeight: FontWeight.w700,
                                  letterSpacing: 1.1,
                                ),
                              ),
                            ),
                            for (final conversation in conversations)
                              if (_dateGroupFor(conversation) == groupName)
                                _buildConversationTile(context, conversation),
                          ],
                      ],
                    ),

              // ListView.builder(
              //     padding: const EdgeInsets.symmetric(horizontal: 10),
              //     itemCount: conversations.length,
              //     itemBuilder: (context, index) {
              //       final conversation = conversations[index];
              //       final id = conversation['id']?.toString() ?? '';
              //       final title =
              //           conversation['title']?.toString().trim() ?? '';
              //       final isActive = id == activeConversationId;

              //       return Padding(
              //         padding: const EdgeInsets.only(bottom: 5),
              //         child: Material(
              //           color: isActive
              //               ? _drawerAccent.withValues(alpha: 0.10)
              //               : Colors.transparent,
              //           borderRadius: BorderRadius.circular(12),
              //           child: ListTile(
              //             dense: true,
              //             shape: RoundedRectangleBorder(
              //               borderRadius: BorderRadius.circular(12),
              //             ),
              //             leading: Icon(
              //               Icons.chat_bubble_outline_rounded,
              //               size: 19,
              //               color: isActive
              //                   ? _drawerAccent
              //                   : _drawerMuted,
              //             ),
              //             title: Text(
              //               title.isEmpty || title == 'New Chat'
              //                   ? 'New conversation'
              //                   : title,
              //               maxLines: 2,
              //               overflow: TextOverflow.ellipsis,
              //               style: TextStyle(
              //                 color: Colors.white,
              //                 fontSize: 13,
              //                 fontWeight: isActive
              //                     ? FontWeight.w600
              //                     : FontWeight.w400,
              //               ),
              //             ),
              //             trailing: IconButton(
              //               tooltip: 'Delete conversation',
              //               visualDensity: VisualDensity.compact,
              //               onPressed: id.isEmpty
              //                   ? null
              //                   : () => _confirmDelete(
              //                         context,
              //                         id,
              //                         title,
              //                       ),
              //               icon: const Icon(
              //                 Icons.delete_outline_rounded,
              //                 size: 19,
              //                 color: _drawerMuted,
              //               ),
              //             ),
              //             onTap: id.isEmpty
              //                 ? null
              //                 : () {
              //                     Navigator.pop(context);
              //                     onSelectConversation(id);
              //                   },
              //           ),
              //         ),
              //       );
              //     },
              //   ),
            ),
            const Divider(color: _drawerSurface, height: 1),
            const Padding(
              padding: EdgeInsets.all(18),
              child: Row(
                children: [
                  Icon(
                    Icons.lock_outline_rounded,
                    size: 16,
                    color: _drawerMuted,
                  ),
                  SizedBox(width: 8),
                  Text(
                    'Your chats, organized in one place',
                    style: TextStyle(color: _drawerMuted, fontSize: 11),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  String _dateGroupFor(Map<String, dynamic> conversation) {
    // Prefer the last-updated date; fall back to the creation date.
    final updatedAt = conversation['updated_at']?.toString();
    final createdAt = conversation['created_at']?.toString();

    final parsedDate =
        DateTime.tryParse(updatedAt ?? '') ??
        DateTime.tryParse(createdAt ?? '');

    if (parsedDate == null) {
      return 'Older';
    }

    final chatDate = parsedDate.toLocal();
    final now = DateTime.now();

    // Compare calendar dates rather than exact times.
    final today = DateTime(now.year, now.month, now.day);
    final conversationDay = DateTime(
      chatDate.year,
      chatDate.month,
      chatDate.day,
    );

    if (conversationDay == today) {
      return 'Today';
    }

    if (conversationDay == today.subtract(const Duration(days: 1))) {
      return 'Yesterday';
    }

    if (conversationDay.isAfter(today.subtract(const Duration(days: 7)))) {
      return 'Previous 7 Days';
    }

    return 'Older';
  }

  
Widget _buildConversationTile(
  BuildContext context,
  Map<String, dynamic> conversation,
) {
  final id = conversation['id']?.toString() ?? '';
  final title = conversation['title']?.toString().trim() ?? '';
  final isActive = id == activeConversationId;
  final displayTitle =
      title.isEmpty || title == 'New Chat' ? 'New conversation' : title;

  return Padding(
    padding: const EdgeInsets.only(bottom: 6),
    child: Material(
      color: isActive
          ? _drawerAccent.withValues(alpha: 0.10)
          : Colors.transparent,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: id.isEmpty
            ? null
            : () {
                Navigator.pop(context);
                onSelectConversation(id);
              },
        child: Container(
          padding: const EdgeInsets.fromLTRB(12, 10, 4, 10),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: isActive
                  ? _drawerAccent.withValues(alpha: 0.28)
                  : Colors.transparent,
            ),
          ),
          child: Row(
            children: [
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: isActive
                      ? _drawerAccent.withValues(alpha: 0.14)
                      : _drawerSurface,
                  borderRadius: BorderRadius.circular(11),
                ),
                child: Icon(
                  isActive
                      ? Icons.chat_rounded
                      : Icons.chat_bubble_outline_rounded,
                  size: 17,
                  color: isActive ? _drawerAccent : _drawerMuted,
                ),
              ),
              const SizedBox(width: 11),
              Expanded(
                child: Text(
                  displayTitle,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 13,
                    height: 1.4,
                    fontWeight:
                        isActive ? FontWeight.w600 : FontWeight.w400,
                  ),
                ),
              ),
              IconButton(
                tooltip: 'Delete conversation',
                visualDensity: VisualDensity.compact,
                onPressed: id.isEmpty
                    ? null
                    : () => _confirmDelete(context, id, title),
                icon: const Icon(
                  Icons.delete_outline_rounded,
                  size: 18,
                  color: _drawerMuted,
                ),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}

  Future<void> _confirmDelete(
    BuildContext context,
    String id,
    String title,
  ) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: _drawerBackground,
        title: const Text('Delete conversation?'),
        content: Text(
          'Delete "${title.isEmpty ? 'New conversation' : title}"? '
          'This cannot be undone.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text(
              'Delete',
              style: TextStyle(color: Colors.redAccent),
            ),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      onDeleteConversation(id);
    }
  }
}
