import 'package:flutter/material.dart';
import '../models/user_model.dart';
import 'user_avatar.dart';

class UserTile extends StatelessWidget {
  final UserModel user;
  final VoidCallback onTap;

  const UserTile({super.key, required this.user, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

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
          userId: user.id,
          name: user.name,
          photoUrl: user.photoUrl,
          radius: 24,
          showOnlineDot: true,
          isOnline: user.isOnline,
        ),
        title: Text(
          user.name,
          style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w600),
        ),
        subtitle: Text(
          user.bio.isNotEmpty ? user.bio : user.email,
          style: theme.textTheme.bodySmall?.copyWith(color: colorScheme.onSurfaceVariant),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        trailing: Icon(Icons.chat_bubble_outline_rounded, color: colorScheme.primary),
        onTap: onTap,
      ),
    );
  }
}
