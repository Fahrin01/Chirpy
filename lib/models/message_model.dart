import 'package:cloud_firestore/cloud_firestore.dart';

enum MessageStatus { sent, delivered, seen }

class MessageModel {
  final String id;
  final String senderId;
  final String receiverId; // empty for group messages
  final String message;
  final DateTime? timestamp;
  final String messageType; // 'text' | 'image'
  final String imageUrl;
  final MessageStatus status; // meaningful for 1-to-1 chats
  final List<String> seenBy; // meaningful for group chats
  final String? replyToMessageId;
  final String? replyToText;
  final String? replyToSenderName;
  final Map<String, String> reactions; // userId -> emoji
  final bool isDeleted;

  MessageModel({
    required this.id,
    required this.senderId,
    required this.receiverId,
    required this.message,
    this.timestamp,
    this.messageType = 'text',
    this.imageUrl = '',
    this.status = MessageStatus.sent,
    this.seenBy = const [],
    this.replyToMessageId,
    this.replyToText,
    this.replyToSenderName,
    this.reactions = const {},
    this.isDeleted = false,
  });

  bool get isImage => messageType == 'image';
  bool get isReply => replyToMessageId != null && replyToMessageId!.isNotEmpty;

  static MessageStatus _statusFromString(String? s) {
    switch (s) {
      case 'delivered':
        return MessageStatus.delivered;
      case 'seen':
        return MessageStatus.seen;
      default:
        return MessageStatus.sent;
    }
  }

  static String statusToString(MessageStatus s) {
    switch (s) {
      case MessageStatus.delivered:
        return 'delivered';
      case MessageStatus.seen:
        return 'seen';
      case MessageStatus.sent:
        return 'sent';
    }
  }

  factory MessageModel.fromMap(Map<String, dynamic> map, String id) {
    DateTime? ts;
    if (map['timestamp'] != null && map['timestamp'] is Timestamp) {
      ts = (map['timestamp'] as Timestamp).toDate();
    }
    Map<String, String> reactions = {};
    if (map['reactions'] != null && map['reactions'] is Map) {
      reactions = Map<String, String>.from(map['reactions']);
    }
    List<String> seenBy = [];
    if (map['seenBy'] != null) {
      seenBy = List<String>.from(map['seenBy']);
    }

    return MessageModel(
      id: id,
      senderId: map['senderId'] ?? '',
      receiverId: map['receiverId'] ?? '',
      message: map['message'] ?? '',
      timestamp: ts,
      messageType: map['messageType'] ?? 'text',
      imageUrl: map['imageUrl'] ?? '',
      status: _statusFromString(map['status']),
      seenBy: seenBy,
      replyToMessageId: map['replyToMessageId'],
      replyToText: map['replyToText'],
      replyToSenderName: map['replyToSenderName'],
      reactions: reactions,
      isDeleted: map['isDeleted'] ?? false,
    );
  }

  factory MessageModel.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>? ?? {};
    return MessageModel.fromMap(data, doc.id);
  }

  Map<String, dynamic> toMap() {
    return {
      'senderId': senderId,
      'receiverId': receiverId,
      'message': message,
      'timestamp': timestamp != null
          ? Timestamp.fromDate(timestamp!)
          : FieldValue.serverTimestamp(),
      'messageType': messageType,
      'imageUrl': imageUrl,
      'status': statusToString(status),
      'seenBy': seenBy,
      'replyToMessageId': replyToMessageId,
      'replyToText': replyToText,
      'replyToSenderName': replyToSenderName,
      'reactions': reactions,
      'isDeleted': isDeleted,
    };
  }
}
