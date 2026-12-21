import 'package:cloud_firestore/cloud_firestore.dart';

class GroupModel {
  final String id;
  final String name;
  final String photoUrl;
  final List<String> members;
  final List<String> admins;
  final DateTime? createdAt;
  final String lastMessage;
  final DateTime? lastMessageAt;
  final String lastMessageSenderName;

  GroupModel({
    required this.id,
    required this.name,
    this.photoUrl = '',
    required this.members,
    required this.admins,
    this.createdAt,
    this.lastMessage = '',
    this.lastMessageAt,
    this.lastMessageSenderName = '',
  });

  factory GroupModel.fromMap(Map<String, dynamic> map, String id) {
    DateTime? createdAt;
    if (map['createdAt'] != null && map['createdAt'] is Timestamp) {
      createdAt = (map['createdAt'] as Timestamp).toDate();
    }
    DateTime? lastMessageAt;
    if (map['lastMessageAt'] != null && map['lastMessageAt'] is Timestamp) {
      lastMessageAt = (map['lastMessageAt'] as Timestamp).toDate();
    }

    return GroupModel(
      id: id,
      name: map['name'] ?? 'Unnamed Group',
      photoUrl: map['photoUrl'] ?? '',
      members: List<String>.from(map['members'] ?? []),
      admins: List<String>.from(map['admins'] ?? []),
      createdAt: createdAt,
      lastMessage: map['lastMessage'] ?? '',
      lastMessageAt: lastMessageAt,
      lastMessageSenderName: map['lastMessageSenderName'] ?? '',
    );
  }

  factory GroupModel.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>? ?? {};
    return GroupModel.fromMap(data, doc.id);
  }

  Map<String, dynamic> toMap() {
    return {
      'name': name,
      'photoUrl': photoUrl,
      'members': members,
      'admins': admins,
      'createdAt': createdAt != null
          ? Timestamp.fromDate(createdAt!)
          : FieldValue.serverTimestamp(),
      'lastMessage': lastMessage,
      'lastMessageAt': lastMessageAt != null
          ? Timestamp.fromDate(lastMessageAt!)
          : FieldValue.serverTimestamp(),
      'lastMessageSenderName': lastMessageSenderName,
    };
  }

  bool isAdmin(String userId) => admins.contains(userId);
}
