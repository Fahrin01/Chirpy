import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import '../models/group_model.dart';
import '../providers/auth_provider.dart';
import '../providers/group_provider.dart';
import '../widgets/user_avatar.dart';
import 'create_group_screen.dart';
import 'group_chat_screen.dart';

class GroupsScreen extends StatelessWidget {
  const GroupsScreen({super.key});

  String _formatTime(DateTime? dateTime) {
    if (dateTime == null) return '';
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final date = DateTime(dateTime.year, dateTime.month, dateTime.day);
    if (date == today) return DateFormat('h:mm a').format(dateTime);
    if (date == today.subtract(const Duration(days: 1))) return 'Yesterday';
    if (now.difference(dateTime).inDays < 7) return DateFormat('EEEE').format(dateTime);
    return DateFormat('MMM d').format(dateTime);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final currentUserId = Provider.of<AuthProvider>(context).currentUser?.id ?? '';
    final groupProvider = Provider.of<GroupProvider>(context, listen: false);

    return Scaffold(
      appBar: AppBar(title: const Text('Groups', style: TextStyle(fontWeight: FontWeight.bold)), elevation: 0),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const CreateGroupScreen())),
        icon: const Icon(Icons.add_rounded),
        label: const Text('New Group'),
      ),
      body: StreamBuilder<List<GroupModel>>(
        stream: groupProvider.streamUserGroups(currentUserId),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            return Center(child: Text('Error loading groups: ${snapshot.error}'));
          }

          final groups = snapshot.data ?? [];
          if (groups.isEmpty) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.groups_outlined, size: 64, color: colorScheme.onSurfaceVariant.withValues(alpha: 0.4)),
                  const SizedBox(height: 12),
                  Text('No groups yet.', style: theme.textTheme.titleMedium?.copyWith(color: colorScheme.onSurfaceVariant)),
                  const SizedBox(height: 4),
                  Text('Tap "New Group" to create one!',
                      style: theme.textTheme.bodySmall?.copyWith(color: colorScheme.onSurfaceVariant.withValues(alpha: 0.7))),
                ],
              ),
            );
          }

          return ListView.builder(
            itemCount: groups.length,
            physics: const BouncingScrollPhysics(),
            padding: const EdgeInsets.only(bottom: 80, top: 4),
            itemBuilder: (context, index) {
              final group = groups[index];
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
                  leading: UserAvatar(userId: group.id, name: group.name, photoUrl: group.photoUrl, radius: 24),
                  title: Text(group.name,
                      style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w600),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis),
                  subtitle: Text(
                    group.lastMessage.isNotEmpty
                        ? '${group.lastMessageSenderName.isNotEmpty ? '${group.lastMessageSenderName}: ' : ''}${group.lastMessage}'
                        : '${group.members.length} members',
                    style: theme.textTheme.bodyMedium?.copyWith(color: colorScheme.onSurfaceVariant),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  trailing: group.lastMessageAt != null
                      ? Text(_formatTime(group.lastMessageAt),
                          style: theme.textTheme.labelSmall?.copyWith(color: colorScheme.onSurfaceVariant))
                      : null,
                  onTap: () => Navigator.of(context)
                      .push(MaterialPageRoute(builder: (_) => GroupChatScreen(groupId: group.id))),
                ),
              );
            },
          );
        },
      ),
    );
  }
}
