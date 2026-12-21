import 'dart:io';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';
import '../models/group_model.dart';
import '../models/user_model.dart';
import '../providers/auth_provider.dart';
import '../providers/group_provider.dart';
import '../services/firestore_service.dart';
import '../services/storage_service.dart';
import '../widgets/user_avatar.dart';
import 'home_screen.dart';

class GroupInfoScreen extends StatefulWidget {
  final String groupId;

  const GroupInfoScreen({super.key, required this.groupId});

  @override
  State<GroupInfoScreen> createState() => _GroupInfoScreenState();
}

class _GroupInfoScreenState extends State<GroupInfoScreen> {
  final FirestoreService _firestoreService = FirestoreService();
  final StorageService _storageService = StorageService();
  bool _busy = false;

  Future<void> _renameGroup(BuildContext context, GroupModel group) async {
    final controller = TextEditingController(text: group.name);
    final newName = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Rename Group'),
        content: TextField(controller: controller, decoration: const InputDecoration(labelText: 'Group Name')),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
          FilledButton(onPressed: () => Navigator.pop(ctx, controller.text.trim()), child: const Text('Save')),
        ],
      ),
    );
    if (newName == null || newName.isEmpty || newName == group.name) return;
    final groupProvider = Provider.of<GroupProvider>(context, listen: false);
    await groupProvider.updateGroupInfo(groupId: widget.groupId, name: newName);
  }

  Future<void> _changePhoto(BuildContext context) async {
    final picked = await ImagePicker().pickImage(source: ImageSource.gallery, imageQuality: 80);
    if (picked == null) return;
    setState(() => _busy = true);
    try {
      final url = await _storageService.uploadGroupImage(widget.groupId, File(picked.path));
      final groupProvider = Provider.of<GroupProvider>(context, listen: false);
      await groupProvider.updateGroupInfo(groupId: widget.groupId, photoUrl: url);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _addMembers(BuildContext context, GroupModel group) async {
    final currentUserId = Provider.of<AuthProvider>(context, listen: false).currentUser?.id ?? '';
    final groupProvider = Provider.of<GroupProvider>(context, listen: false);

    final selected = await showModalBottomSheet<List<String>>(
      context: context,
      isScrollControlled: true,
      builder: (ctx) => _AddMembersSheet(existingMembers: group.members, currentUserId: currentUserId),
    );
    if (selected == null || selected.isEmpty) return;
    for (final userId in selected) {
      await groupProvider.addMember(widget.groupId, userId);
    }
  }

  Future<void> _removeMember(BuildContext context, String userId) async {
    final groupProvider = Provider.of<GroupProvider>(context, listen: false);
    await groupProvider.removeMember(widget.groupId, userId);
  }

  Future<void> _leaveGroup(BuildContext context) async {
    final currentUserId = Provider.of<AuthProvider>(context, listen: false).currentUser?.id;
    if (currentUserId == null) return;

    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Leave Group?'),
        content: const Text('You will no longer receive messages from this group.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: Colors.red),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Leave'),
          ),
        ],
      ),
    );
    if (confirm != true) return;

    final groupProvider = Provider.of<GroupProvider>(context, listen: false);
    await groupProvider.removeMember(widget.groupId, currentUserId);

    if (!context.mounted) return;
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(builder: (_) => const HomeScreen()),
      (route) => false,
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final currentUserId = Provider.of<AuthProvider>(context).currentUser?.id ?? '';

    return Scaffold(
      appBar: AppBar(title: const Text('Group Info'), elevation: 0),
      body: StreamBuilder<GroupModel?>(
        stream: _firestoreService.streamGroupById(widget.groupId),
        builder: (context, snapshot) {
          final group = snapshot.data;
          if (group == null) {
            return const Center(child: CircularProgressIndicator());
          }
          final isAdmin = group.isAdmin(currentUserId);

          return ListView(
            padding: const EdgeInsets.symmetric(vertical: 20),
            children: [
              Center(
                child: Stack(
                  alignment: Alignment.bottomRight,
                  children: [
                    UserAvatar(userId: group.id, name: group.name, photoUrl: group.photoUrl, radius: 54),
                    if (isAdmin)
                      Positioned(
                        right: 0,
                        bottom: 0,
                        child: InkWell(
                          borderRadius: BorderRadius.circular(20),
                          onTap: _busy ? null : () => _changePhoto(context),
                          child: Container(
                            padding: const EdgeInsets.all(8),
                            decoration: BoxDecoration(
                              color: colorScheme.primary,
                              shape: BoxShape.circle,
                              border: Border.all(color: colorScheme.surface, width: 2),
                            ),
                            child: _busy
                                ? const SizedBox(
                                    width: 16, height: 16,
                                    child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                                : const Icon(Icons.camera_alt_rounded, size: 18, color: Colors.white),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              Center(
                child: GestureDetector(
                  onTap: isAdmin ? () => _renameGroup(context, group) : null,
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(group.name, style: theme.textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.bold)),
                      if (isAdmin) ...[
                        const SizedBox(width: 6),
                        Icon(Icons.edit_outlined, size: 18, color: colorScheme.onSurfaceVariant),
                      ],
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 4),
              Center(
                child: Text('${group.members.length} members',
                    style: theme.textTheme.bodySmall?.copyWith(color: colorScheme.onSurfaceVariant)),
              ),
              const SizedBox(height: 24),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text('Members', style: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.bold)),
                    if (isAdmin)
                      TextButton.icon(
                        onPressed: () => _addMembers(context, group),
                        icon: const Icon(Icons.person_add_alt_rounded, size: 18),
                        label: const Text('Add'),
                      ),
                  ],
                ),
              ),
              FutureBuilder<List<UserModel>>(
                future: _fetchMembers(group.members),
                builder: (context, memberSnapshot) {
                  final members = memberSnapshot.data ?? [];
                  return Column(
                    children: members.map((m) {
                      final memberIsAdmin = group.isAdmin(m.id);
                      return ListTile(
                        leading: UserAvatar(userId: m.id, name: m.name, photoUrl: m.photoUrl, radius: 20),
                        title: Text(m.name),
                        subtitle: Text(memberIsAdmin ? 'Admin' : 'Member'),
                        trailing: (isAdmin && m.id != currentUserId)
                            ? IconButton(
                                icon: const Icon(Icons.remove_circle_outline, color: Colors.red),
                                onPressed: () => _removeMember(context, m.id),
                              )
                            : null,
                      );
                    }).toList(),
                  );
                },
              ),
              const SizedBox(height: 24),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: SizedBox(
                  width: double.infinity,
                  child: OutlinedButton.icon(
                    onPressed: () => _leaveGroup(context),
                    icon: const Icon(Icons.exit_to_app_rounded, color: Colors.red),
                    label: const Text('Leave Group', style: TextStyle(color: Colors.red, fontWeight: FontWeight.bold)),
                    style: OutlinedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      side: const BorderSide(color: Colors.red),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    ),
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  Future<List<UserModel>> _fetchMembers(List<String> memberIds) async {
    final futures = memberIds.map((id) => _firestoreService.getUserById(id));
    final results = await Future.wait(futures);
    return results.whereType<UserModel>().toList();
  }
}

class _AddMembersSheet extends StatefulWidget {
  final List<String> existingMembers;
  final String currentUserId;

  const _AddMembersSheet({required this.existingMembers, required this.currentUserId});

  @override
  State<_AddMembersSheet> createState() => _AddMembersSheetState();
}

class _AddMembersSheetState extends State<_AddMembersSheet> {
  final Set<String> _selected = {};

  @override
  Widget build(BuildContext context) {
    return DraggableScrollableSheet(
      initialChildSize: 0.7,
      minChildSize: 0.4,
      maxChildSize: 0.9,
      expand: false,
      builder: (context, scrollController) {
        return Column(
          children: [
            const SizedBox(height: 12),
            Text('Add Members', style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold)),
            const SizedBox(height: 8),
            Expanded(
              child: StreamBuilder<QuerySnapshot>(
                stream: FirebaseFirestore.instance.collection('users').snapshots(),
                builder: (context, snapshot) {
                  if (!snapshot.hasData) return const Center(child: CircularProgressIndicator());
                  final users = snapshot.data!.docs
                      .map((doc) => UserModel.fromFirestore(doc))
                      .where((u) => !widget.existingMembers.contains(u.id))
                      .toList();

                  if (users.isEmpty) {
                    return const Center(child: Text('Everyone is already in this group.'));
                  }

                  return ListView.builder(
                    controller: scrollController,
                    itemCount: users.length,
                    itemBuilder: (context, index) {
                      final user = users[index];
                      final selected = _selected.contains(user.id);
                      return CheckboxListTile(
                        value: selected,
                        onChanged: (checked) {
                          setState(() {
                            if (checked == true) {
                              _selected.add(user.id);
                            } else {
                              _selected.remove(user.id);
                            }
                          });
                        },
                        secondary: UserAvatar(userId: user.id, name: user.name, photoUrl: user.photoUrl, radius: 18),
                        title: Text(user.name),
                      );
                    },
                  );
                },
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(16.0),
              child: SizedBox(
                width: double.infinity,
                child: FilledButton(
                  onPressed: () => Navigator.pop(context, _selected.toList()),
                  child: Text('Add (${_selected.length})'),
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}
