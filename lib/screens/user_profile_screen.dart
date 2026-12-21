import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/user_model.dart';
import '../providers/auth_provider.dart';
import '../providers/user_provider.dart';
import '../services/firestore_service.dart';
import '../utils/last_seen_formatter.dart';
import '../widgets/user_avatar.dart';

class UserProfileScreen extends StatelessWidget {
  final UserModel user;

  const UserProfileScreen({super.key, required this.user});

  Future<void> _toggleBlock(BuildContext context, UserModel me, bool isBlocked) async {
    final userProvider = Provider.of<UserProvider>(context, listen: false);
    final authProvider = Provider.of<AuthProvider>(context, listen: false);

    if (isBlocked) {
      await userProvider.unblockUser(me.id, user.id);
    } else {
      final confirm = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: Text('Block ${user.name}?'),
          content: const Text('They will no longer be able to send you messages.'),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
            FilledButton(
              style: FilledButton.styleFrom(backgroundColor: Colors.red),
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('Block'),
            ),
          ],
        ),
      );
      if (confirm != true) return;
      await userProvider.blockUser(me.id, user.id);
    }
    await authProvider.refreshCurrentUser();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final me = Provider.of<AuthProvider>(context).currentUser;
    final firestoreService = FirestoreService();

    return Scaffold(
      appBar: AppBar(title: const Text('Profile'), elevation: 0),
      body: StreamBuilder<UserModel?>(
        stream: firestoreService.streamUserById(user.id),
        initialData: user,
        builder: (context, snapshot) {
          final liveUser = snapshot.data ?? user;
          final isBlocked = me?.hasBlocked(liveUser.id) ?? false;
          final presence = PresenceFormatter.format(isOnline: liveUser.isOnline, lastSeen: liveUser.lastSeen);

          return SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 24.0, vertical: 20.0),
            child: Column(
              children: [
                const SizedBox(height: 12),
                UserAvatar(userId: liveUser.id, name: liveUser.name, photoUrl: liveUser.photoUrl, radius: 54),
                const SizedBox(height: 16),
                Text(liveUser.name, style: theme.textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.bold)),
                const SizedBox(height: 4),
                Text(
                  presence,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: liveUser.isOnline ? const Color(0xFF4CAF50) : colorScheme.onSurfaceVariant,
                  ),
                ),
                if (liveUser.bio.isNotEmpty) ...[
                  const SizedBox(height: 12),
                  Text(liveUser.bio, textAlign: TextAlign.center, style: theme.textTheme.bodyMedium),
                ],
                const SizedBox(height: 28),
                Card(
                  elevation: 0,
                  color: colorScheme.surfaceContainerLow,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16.0),
                    side: BorderSide(color: colorScheme.outlineVariant.withValues(alpha: 0.4)),
                  ),
                  child: ListTile(
                    leading: Icon(Icons.email_outlined, color: colorScheme.primary),
                    title: const Text('Email Address'),
                    subtitle: Text(liveUser.email),
                  ),
                ),
                const SizedBox(height: 28),
                if (me != null)
                  SizedBox(
                    width: double.infinity,
                    child: OutlinedButton.icon(
                      onPressed: () => _toggleBlock(context, me, isBlocked),
                      icon: Icon(
                        isBlocked ? Icons.lock_open_rounded : Icons.block_rounded,
                        color: isBlocked ? colorScheme.primary : Colors.red,
                      ),
                      label: Text(
                        isBlocked ? 'Unblock User' : 'Block User',
                        style: TextStyle(
                          color: isBlocked ? colorScheme.primary : Colors.red,
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      style: OutlinedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 16.0),
                        side: BorderSide(color: isBlocked ? colorScheme.primary : Colors.red),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12.0)),
                      ),
                    ),
                  ),
              ],
            ),
          );
        },
      ),
    );
  }
}
