import 'package:flutter/material.dart';
import '../models/message_model.dart';
import '../services/firestore_service.dart';

class MessageProvider extends ChangeNotifier {
  final FirestoreService _firestoreService = FirestoreService();

  bool _isSending = false;
  String? _errorMessage;

  bool get isSending => _isSending;
  String? get errorMessage => _errorMessage;

  Stream<List<MessageModel>> streamMessages(String chatRoomId, {bool isGroup = false}) {
    return _firestoreService.streamMessages(chatRoomId, isGroup: isGroup);
  }

  Future<bool> sendMessage({
    required String chatRoomId,
    required String senderId,
    required String receiverId,
    required String messageText,
    String messageType = 'text',
    String imageUrl = '',
    String? replyToMessageId,
    String? replyToText,
    String? replyToSenderName,
    bool isGroup = false,
    String? groupSenderName,
  }) async {
    if (messageText.trim().isEmpty && imageUrl.isEmpty) return false;

    _isSending = true;
    _errorMessage = null;
    notifyListeners();

    try {
      await _firestoreService.sendMessage(
        chatRoomId: chatRoomId,
        senderId: senderId,
        receiverId: receiverId,
        messageText: messageText,
        messageType: messageType,
        imageUrl: imageUrl,
        replyToMessageId: replyToMessageId,
        replyToText: replyToText,
        replyToSenderName: replyToSenderName,
        isGroup: isGroup,
        groupSenderName: groupSenderName,
      );
      _isSending = false;
      notifyListeners();
      return true;
    } catch (e) {
      _isSending = false;
      _errorMessage = 'Failed to send message. Please try again.';
      notifyListeners();
      debugPrint('Error sending message: $e');
      return false;
    }
  }

  Future<void> markMessagesAsSeen(String chatRoomId, String currentUserId) {
    return _firestoreService.markMessagesAsSeen(chatRoomId, currentUserId);
  }

  Future<void> markGroupMessageSeen(String groupId, String messageId, String currentUserId) {
    return _firestoreService.markGroupMessageSeen(groupId, messageId, currentUserId);
  }

  Future<void> toggleReaction({
    required String roomId,
    required String messageId,
    required String userId,
    required String emoji,
    bool isGroup = false,
  }) {
    return _firestoreService.toggleReaction(
      roomId: roomId,
      messageId: messageId,
      userId: userId,
      emoji: emoji,
      isGroup: isGroup,
    );
  }

  Future<void> deleteMessageForEveryone({
    required String roomId,
    required String messageId,
    bool isGroup = false,
  }) {
    return _firestoreService.deleteMessageForEveryone(
      roomId: roomId,
      messageId: messageId,
      isGroup: isGroup,
    );
  }
}
