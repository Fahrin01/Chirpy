import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import '../models/chat_model.dart';
import '../models/user_model.dart';
import '../providers/auth_provider.dart';
import '../providers/chat_provider.dart';
import '../widgets/user_avatar.dart';
import 'chat_screen.dart';

class ChatsScreen extends StatefulWidget {
  const ChatsScreen({super.key});

  @override
  State<ChatsScreen> createState() => _ChatsScreenState();
}

class _ChatsScreenState extends State<ChatsScreen> {
  final TextEditingController _searchController = TextEditingController();

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  String _formatLastMessageTime(DateTime? dateTime) {
    if (dateTime == null) return '';
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final date = DateTime(dateTime.year, dateTime.month, dateTime.day);
    if (date == today) return DateFormat('h:mm a').format(dateTime);
    if (date == today.subtract(const Duration(days: 1))) return 'Yesterday';
    if (now.difference(dateTime).inDays < 7) return DateFormat('EEEE').format(dateTime);
    return DateFormat('MMM d').format(dateTime);
  }

  Future<Map<String, UserModel>> _loadUserMap(
      ChatProvider chatProvider, List<ChatModel> chats, String currentUserId) async {
    final map = <String, UserModel>{};
    final futures = chats.map((chat) async {
      final otherUserId = chat.getOtherParticipantId(currentUserId);
      final user = await chatProvider.getUserDetails(otherUserId);
      if (user != null) map[otherUserId] = user;
    });
    await Future.wait(futures);
    return map;
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final authProvider = Provider.of<AuthProvider>(context);
    final chatProvider = Provider.of<ChatProvider>(context, listen: false);
    final currentUserId = authProvider.currentUser?.id ?? '';

    return Scaffold(
      appBar: AppBar(title: const Text('Chats', style: TextStyle(fontWeight: FontWeight.bold)), elevation: 0),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
            child: TextField(
              controller: _searchController,
              onChanged: (val) => setState(() {}),
              decoration: InputDecoration(
                hintText: 'Search chats...',
                prefixIcon: const Icon(Icons.search_rounded),
                suffixIcon: _searchController.text.isNotEmpty
                    ? IconButton(
                        icon: const Icon(Icons.clear_rounded),
                        onPressed: () => setState(() => _searchController.clear()),
                      )
                    : null,
                filled: true,
                fillColor: colorScheme.surfaceContainerHighest.withValues(alpha: 0.5),
                contentPadding: const EdgeInsets.symmetric(vertical: 0.0),
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(16.0), borderSide: BorderSide.none),
              ),
            ),
          ),
          const SizedBox(height: 8.0),
          Expanded(
            child: StreamBuilder<List<ChatModel>>(
              stream: chatProvider.streamUserChats(currentUserId),
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }
                if (snapshot.hasError) return Center(child: Text('Error loading chats: ${snapshot.error}'));

                final chats = snapshot.data ?? [];
                if (chats.isEmpty) {
                  return Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.forum_outlined,
                            size: 64, color: colorScheme.onSurfaceVariant.withValues(alpha: 0.4)),
                        const SizedBox(height: 12),
                        Text('No conversations yet.',
                            style: theme.textTheme.titleMedium?.copyWith(color: colorScheme.onSurfaceVariant)),
                        const SizedBox(height: 4),
                        Text('Discover users in the Users tab to start chatting!',
                            style: theme.textTheme.bodySmall
                                ?.copyWith(color: colorScheme.onSurfaceVariant.withValues(alpha: 0.7))),
                      ],
                    ),
                  );
                }

                return FutureBuilder<Map<String, UserModel>>(
                  future: _loadUserMap(chatProvider, chats, currentUserId),
                  builder: (context, userMapSnapshot) {
                    if (userMapSnapshot.connectionState == ConnectionState.waiting && !userMapSnapshot.hasData) {
                      return const Center(child: CircularProgressIndicator());
                    }
                    final userMap = userMapSnapshot.data ?? {};
                    final query = _searchController.text.trim().toLowerCase();
                    final filteredChats = query.isEmpty
                        ? chats
                        : chats.where((chat) {
                            final otherUserId = chat.getOtherParticipantId(currentUserId);
                            final targetUser = userMap[otherUserId];
                            return (targetUser?.name ?? '').toLowerCase().contains(query);
                          }).toList();

                    if (filteredChats.isEmpty) {
                      return Center(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(Icons.search_off_rounded,
                                size: 64, color: colorScheme.onSurfaceVariant.withValues(alpha: 0.4)),
                            const SizedBox(height: 12),
                            Text('No chats found',
                                style:
                                    theme.textTheme.titleMedium?.copyWith(color: colorScheme.onSurfaceVariant)),
                          ],
                        ),
                      );
                    }

                    return ListView.builder(
                      itemCount: filteredChats.length,
                      physics: const BouncingScrollPhysics(),
                      padding: const EdgeInsets.only(bottom: 16.0),
                      itemBuilder: (context, index) {
                        final chat = filteredChats[index];
                        final otherUserId = chat.getOtherParticipantId(currentUserId);
                        final targetUser = userMap[otherUserId];
                        final displayName = targetUser?.name ?? 'Unknown User';
                        final isUnread = chat.lastMessage.isNotEmpty &&
                            chat.lastMessageSenderId.isNotEmpty &&
                            chat.lastMessageSenderId != currentUserId;

                        return Card(
                          margin: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 4.0),
                          elevation: 0,
                          color: colorScheme.surfaceContainerLow,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(16.0),
                            side: BorderSide(color: colorScheme.outlineVariant.withValues(alpha: 0.3)),
                          ),
                          child: ListTile(
                            contentPadding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 6.0),
                            leading: UserAvatar(
                              userId: otherUserId,
                              name: displayName,
                              photoUrl: targetUser?.photoUrl ?? '',
                              radius: 24,
                              showOnlineDot: true,
                              isOnline: targetUser?.isOnline ?? false,
                            ),
                            title: Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Expanded(
                                  child: Text(displayName,
                                      style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w600),
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis),
                                ),
                                if (chat.lastMessageAt != null)
                                  Text(_formatLastMessageTime(chat.lastMessageAt),
                                      style: theme.textTheme.labelSmall
                                          ?.copyWith(color: colorScheme.onSurfaceVariant)),
                              ],
                            ),
                            subtitle: Padding(
                              padding: const EdgeInsets.only(top: 4.0),
                              child: Text(
                                chat.lastMessage.isNotEmpty ? chat.lastMessage : 'No messages yet',
                                style: theme.textTheme.bodyMedium?.copyWith(
                                  color: isUnread ? colorScheme.primary : colorScheme.onSurfaceVariant,
                                  fontWeight: isUnread ? FontWeight.w600 : FontWeight.normal,
                                  fontStyle: chat.lastMessage.isEmpty ? FontStyle.italic : FontStyle.normal,
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                            onTap: () {
                              if (targetUser != null) {
                                Navigator.of(context).push(MaterialPageRoute(
                                    builder: (_) => ChatScreen(chatRoomId: chat.id, targetUser: targetUser)));
                              }
                            },
                          ),
                        );
                      },
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
