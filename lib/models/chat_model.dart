import 'package:cloud_firestore/cloud_firestore.dart';

class ChatModel {
  final String id;
  final List<String> participants;
  final DateTime? createdAt;
  final String lastMessage;
  final DateTime? lastMessageAt;
  final String lastMessageSenderId;

  ChatModel({
    required this.id,
    required this.participants,
    this.createdAt,
    this.lastMessage = '',
    this.lastMessageAt,
    this.lastMessageSenderId = '',
  });

  factory ChatModel.fromMap(Map<String, dynamic> map, String id) {
    DateTime? createdAt;
    if (map['createdAt'] != null && map['createdAt'] is Timestamp) {
      createdAt = (map['createdAt'] as Timestamp).toDate();
    }
    DateTime? lastMessageAt;
    if (map['lastMessageAt'] != null && map['lastMessageAt'] is Timestamp) {
      lastMessageAt = (map['lastMessageAt'] as Timestamp).toDate();
    }
    List<String> participantsList = [];
    if (map['participants'] != null) {
      participantsList = List<String>.from(map['participants']);
    }

    return ChatModel(
      id: id,
      participants: participantsList,
      createdAt: createdAt,
      lastMessage: map['lastMessage'] ?? '',
      lastMessageAt: lastMessageAt,
      lastMessageSenderId: map['lastMessageSenderId'] ?? '',
    );
  }

  factory ChatModel.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>? ?? {};
    return ChatModel.fromMap(data, doc.id);
  }

  Map<String, dynamic> toMap() {
    return {
      'participants': participants,
      'createdAt': createdAt != null
          ? Timestamp.fromDate(createdAt!)
          : FieldValue.serverTimestamp(),
      'lastMessage': lastMessage,
      'lastMessageAt': lastMessageAt != null
          ? Timestamp.fromDate(lastMessageAt!)
          : FieldValue.serverTimestamp(),
      'lastMessageSenderId': lastMessageSenderId,
    };
  }

  String getOtherParticipantId(String currentUserId) {
    return participants.firstWhere(
      (id) => id != currentUserId,
      orElse: () => '',
    );
  }
}
