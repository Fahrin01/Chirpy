import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';
import '../models/group_model.dart';
import '../models/message_model.dart';
import '../providers/auth_provider.dart';
import '../providers/message_provider.dart';
import '../services/firestore_service.dart';
import '../services/storage_service.dart';
import '../widgets/chat_bubble.dart';
import '../widgets/chat_wallpaper.dart';
import '../widgets/message_input_bar.dart';
import '../widgets/reply_preview_bar.dart';
import '../widgets/user_avatar.dart';
import 'group_info_screen.dart';

class GroupChatScreen extends StatefulWidget {
  final String groupId;

  const GroupChatScreen({super.key, required this.groupId});

  @override
  State<GroupChatScreen> createState() => _GroupChatScreenState();
}

class _GroupChatScreenState extends State<GroupChatScreen> {
  final TextEditingController _messageController = TextEditingController();
  final ScrollController _scrollController = ScrollController();
  final FirestoreService _firestoreService = FirestoreService();
  final StorageService _storageService = StorageService();
  final ImagePicker _imagePicker = ImagePicker();

  MessageModel? _replyingTo;
  bool _uploadingImage = false;

  @override
  void dispose() {
    _messageController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  void _scrollToBottom() {
    if (_scrollController.hasClients) {
      _scrollController.animateTo(
        _scrollController.position.maxScrollExtent,
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeOut,
      );
    }
  }

  Future<void> _sendMessage({String messageType = 'text', String imageUrl = ''}) async {
    final text = _messageController.text.trim();
    if (text.isEmpty && imageUrl.isEmpty) return;

    final authProvider = Provider.of<AuthProvider>(context, listen: false);
    final messageProvider = Provider.of<MessageProvider>(context, listen: false);
    final currentUserId = authProvider.currentUser?.id;
    final currentUserName = authProvider.currentUser?.name ?? '';
    if (currentUserId == null) return;

    _messageController.clear();
    final replying = _replyingTo;
    setState(() => _replyingTo = null);

    await messageProvider.sendMessage(
      chatRoomId: widget.groupId,
      senderId: currentUserId,
      receiverId: '',
      messageText: text,
      messageType: messageType,
      imageUrl: imageUrl,
      replyToMessageId: replying?.id,
      replyToText: replying?.isImage == true ? '📷 Photo' : replying?.message,
      replyToSenderName: replying?.senderId == currentUserId ? currentUserName : replying?.replyToSenderName,
      isGroup: true,
      groupSenderName: currentUserName,
    );

    _scrollToBottom();
  }

  Future<void> _pickAndSendImage() async {
    final source = await showModalBottomSheet<ImageSource>(
      context: context,
      builder: (ctx) => SafeArea(
        child: Wrap(
          children: [
            ListTile(
              leading: const Icon(Icons.photo_library_outlined),
              title: const Text('Gallery'),
              onTap: () => Navigator.pop(ctx, ImageSource.gallery),
            ),
            ListTile(
              leading: const Icon(Icons.camera_alt_outlined),
              title: const Text('Camera'),
              onTap: () => Navigator.pop(ctx, ImageSource.camera),
            ),
          ],
        ),
      ),
    );
    if (source == null) return;

    try {
      final picked = await _imagePicker.pickImage(source: source, imageQuality: 75);
      if (picked == null) return;

      setState(() => _uploadingImage = true);
      final url = await _storageService.uploadChatImage(widget.groupId, File(picked.path));
      setState(() => _uploadingImage = false);

      await _sendMessage(messageType: 'image', imageUrl: url);
    } catch (e) {
      setState(() => _uploadingImage = false);
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('Image upload failed: $e'), backgroundColor: Colors.red));
      }
    }
  }

  Future<void> _handleDelete(MessageModel message) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete message?'),
        content: const Text('This will delete the message for everyone in this group.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: Colors.red),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (confirm != true) return;
    await _firestoreService.deleteMessageForEveryone(roomId: widget.groupId, messageId: message.id, isGroup: true);
  }

  Future<void> _handleReact(MessageModel message, String emoji) async {
    final currentUserId = Provider.of<AuthProvider>(context, listen: false).currentUser?.id;
    if (currentUserId == null) return;
    await _firestoreService.toggleReaction(
      roomId: widget.groupId,
      messageId: message.id,
      userId: currentUserId,
      emoji: emoji,
      isGroup: true,
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final messageProvider = Provider.of<MessageProvider>(context);
    final currentUserId = Provider.of<AuthProvider>(context).currentUser?.id ?? '';

    return Scaffold(
      appBar: AppBar(
        titleSpacing: 0,
        title: StreamBuilder<GroupModel?>(
          stream: _firestoreService.streamGroupById(widget.groupId),
          builder: (context, snapshot) {
            final group = snapshot.data;
            return InkWell(
              onTap: () => Navigator.of(context)
                  .push(MaterialPageRoute(builder: (_) => GroupInfoScreen(groupId: widget.groupId))),
              child: Row(
                children: [
                  UserAvatar(
                    userId: widget.groupId,
                    name: group?.name ?? '...',
                    photoUrl: group?.photoUrl ?? '',
                    radius: 18,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          group?.name ?? 'Loading...',
                          style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        Text(
                          '${group?.members.length ?? 0} members',
                          style: theme.textTheme.labelSmall?.copyWith(color: colorScheme.onSurfaceVariant),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            );
          },
        ),
      ),
      body: ChatWallpaper(
        child: Column(
          children: [
            Expanded(
              child: StreamBuilder<List<MessageModel>>(
                stream: messageProvider.streamMessages(widget.groupId, isGroup: true),
                builder: (context, snapshot) {
                  if (snapshot.connectionState == ConnectionState.waiting) {
                    return const Center(child: CircularProgressIndicator());
                  }
                  final messages = snapshot.data ?? [];

                  if (messages.isEmpty) {
                    return Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(Icons.groups_outlined, size: 56, color: colorScheme.primary.withValues(alpha: 0.5)),
                          const SizedBox(height: 12),
                          Text(
                            'No messages yet — say hello!',
                            style: theme.textTheme.titleMedium?.copyWith(color: colorScheme.onSurfaceVariant),
                          ),
                        ],
                      ),
                    );
                  }

                  WidgetsBinding.instance.addPostFrameCallback((_) => _scrollToBottom());

                  for (final msg in messages) {
                    if (!msg.seenBy.contains(currentUserId)) {
                      messageProvider.markGroupMessageSeen(widget.groupId, msg.id, currentUserId);
                    }
                  }

                  return ListView.builder(
                    controller: _scrollController,
                    padding: const EdgeInsets.symmetric(vertical: 12.0),
                    itemCount: messages.length,
                    itemBuilder: (context, index) {
                      final msg = messages[index];
                      final isMe = msg.senderId == currentUserId;
                      return ChatBubble(
                        key: ValueKey(msg.id),
                        message: msg,
                        isMe: isMe,
                        currentUserId: currentUserId,
                        onSwipeReply: (m) => setState(() => _replyingTo = m),
                        onDelete: _handleDelete,
                        onReact: _handleReact,
                      );
                    },
                  );
                },
              ),
            ),
            if (_uploadingImage)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 6),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    SizedBox(width: 14, height: 14, child: CircularProgressIndicator(strokeWidth: 2)),
                    SizedBox(width: 8),
                    Text('Uploading image...', style: TextStyle(fontSize: 12)),
                  ],
                ),
              ),
            if (_replyingTo != null)
              ReplyPreviewBar(
                senderName: _replyingTo!.replyToSenderName ?? 'a member',
                text: _replyingTo!.isImage ? '📷 Photo' : _replyingTo!.message,
                onCancel: () => setState(() => _replyingTo = null),
              ),
            MessageInputBar(
              controller: _messageController,
              onSend: () => _sendMessage(),
              onPickImage: _pickAndSendImage,
              isSending: messageProvider.isSending || _uploadingImage,
            ),
          ],
        ),
      ),
    );
  }
}
