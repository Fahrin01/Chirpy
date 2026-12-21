import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';
import '../models/message_model.dart';
import '../models/user_model.dart';
import '../providers/auth_provider.dart';
import '../providers/message_provider.dart';
import '../providers/user_provider.dart';
import '../services/firestore_service.dart';
import '../services/storage_service.dart';
import '../utils/last_seen_formatter.dart';
import '../widgets/chat_bubble.dart';
import '../widgets/chat_wallpaper.dart';
import '../widgets/message_input_bar.dart';
import '../widgets/reply_preview_bar.dart';
import '../widgets/user_avatar.dart';
import 'user_profile_screen.dart';

class ChatScreen extends StatefulWidget {
  final String chatRoomId;
  final UserModel targetUser;

  const ChatScreen({super.key, required this.chatRoomId, required this.targetUser});

  @override
  State<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen> {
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

    final success = await messageProvider.sendMessage(
      chatRoomId: widget.chatRoomId,
      senderId: currentUserId,
      receiverId: widget.targetUser.id,
      messageText: text,
      messageType: messageType,
      imageUrl: imageUrl,
      replyToMessageId: replying?.id,
      replyToText: replying?.isImage == true ? '📷 Photo' : replying?.message,
      replyToSenderName: replying != null
          ? (replying.senderId == currentUserId ? currentUserName : widget.targetUser.name)
          : null,
    );

    if (success) {
      _scrollToBottom();
    } else if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(messageProvider.errorMessage ?? 'Failed to send message.'), backgroundColor: Colors.red),
      );
    }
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
      final url = await _storageService.uploadChatImage(widget.chatRoomId, File(picked.path));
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

  void _handleReply(MessageModel message) {
    setState(() => _replyingTo = message);
  }

  Future<void> _handleDelete(MessageModel message) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete message?'),
        content: const Text('This will delete the message for everyone in this chat.'),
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
    await _firestoreService.deleteMessageForEveryone(roomId: widget.chatRoomId, messageId: message.id);
  }

  Future<void> _handleReact(MessageModel message, String emoji) async {
    final authProvider = Provider.of<AuthProvider>(context, listen: false);
    final currentUserId = authProvider.currentUser?.id;
    if (currentUserId == null) return;
    await _firestoreService.toggleReaction(
      roomId: widget.chatRoomId,
      messageId: message.id,
      userId: currentUserId,
      emoji: emoji,
    );
  }

  String _getInitials(String name) {
    final parts = name.trim().split(' ');
    if (parts.isEmpty || parts[0].isEmpty) return '?';
    if (parts.length == 1) return parts[0][0].toUpperCase();
    return (parts[0][0] + parts[parts.length - 1][0]).toUpperCase();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final authProvider = Provider.of<AuthProvider>(context);
    final messageProvider = Provider.of<MessageProvider>(context);
    final currentUserId = authProvider.currentUser?.id ?? '';
    final me = authProvider.currentUser;

    // Mark incoming messages as seen once we're viewing this chat
    messageProvider.markMessagesAsSeen(widget.chatRoomId, currentUserId);

    return Scaffold(
      appBar: AppBar(
        titleSpacing: 0,
        title: InkWell(
          onTap: () => Navigator.of(context)
              .push(MaterialPageRoute(builder: (_) => UserProfileScreen(user: widget.targetUser))),
          child: Row(
            children: [
              UserAvatar(userId: widget.targetUser.id, name: widget.targetUser.name, photoUrl: widget.targetUser.photoUrl, radius: 18),
              const SizedBox(width: 12),
              Expanded(
                child: StreamBuilder<UserModel?>(
                  stream: _firestoreService.streamUserById(widget.targetUser.id),
                  initialData: widget.targetUser,
                  builder: (context, snapshot) {
                    final user = snapshot.data ?? widget.targetUser;
                    final presence = PresenceFormatter.format(isOnline: user.isOnline, lastSeen: user.lastSeen);
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(user.name,
                            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis),
                        Text(
                          presence.isEmpty ? ' ' : presence,
                          style: theme.textTheme.labelSmall?.copyWith(
                            color: user.isOnline ? const Color(0xFF4CAF50) : colorScheme.onSurfaceVariant,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
      body: ChatWallpaper(
        child: Column(
          children: [
            if (me != null && me.hasBlocked(widget.targetUser.id))
              Container(
                width: double.infinity,
                color: Colors.red.withValues(alpha: 0.15),
                padding: const EdgeInsets.all(10),
                child: const Text(
                  'You have blocked this user. Unblock from their profile to send messages.',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 12.5),
                ),
              ),
            Expanded(
              child: StreamBuilder<List<MessageModel>>(
                stream: messageProvider.streamMessages(widget.chatRoomId),
                builder: (context, snapshot) {
                  if (snapshot.connectionState == ConnectionState.waiting) {
                    return const Center(child: CircularProgressIndicator());
                  }
                  if (snapshot.hasError) {
                    return Center(child: Text('Error loading messages: ${snapshot.error}'));
                  }

                  final messages = snapshot.data ?? [];

                  if (messages.isEmpty) {
                    return Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(Icons.waving_hand_outlined, size: 56, color: colorScheme.primary.withValues(alpha: 0.5)),
                          const SizedBox(height: 12),
                          Text('No messages yet — say hello!',
                              style: theme.textTheme.titleMedium?.copyWith(color: colorScheme.onSurfaceVariant)),
                        ],
                      ),
                    );
                  }

                  WidgetsBinding.instance.addPostFrameCallback((_) => _scrollToBottom());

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
                        onSwipeReply: _handleReply,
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
                senderName: _replyingTo!.senderId == currentUserId ? 'yourself' : widget.targetUser.name,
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
