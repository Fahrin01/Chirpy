import 'package:cloud_firestore/cloud_firestore.dart';

class UserModel {
  final String id;
  final String name;
  final String email;
  final String passwordHash;
  final DateTime? createdAt;
  final DateTime? lastSeen;
  final String photoUrl;
  final String bio;
  final bool isOnline;
  final List<String> blockedUsers;

  UserModel({
    required this.id,
    required this.name,
    required this.email,
    required this.passwordHash,
    this.createdAt,
    this.lastSeen,
    this.photoUrl = '',
    this.bio = '',
    this.isOnline = false,
    this.blockedUsers = const [],
  });

  factory UserModel.fromMap(Map<String, dynamic> map, String id) {
    DateTime? createdAt;
    if (map['createdAt'] != null) {
      if (map['createdAt'] is Timestamp) {
        createdAt = (map['createdAt'] as Timestamp).toDate();
      } else if (map['createdAt'] is String) {
        createdAt = DateTime.tryParse(map['createdAt']);
      }
    }
    DateTime? lastSeen;
    if (map['lastSeen'] != null && map['lastSeen'] is Timestamp) {
      lastSeen = (map['lastSeen'] as Timestamp).toDate();
    }
    List<String> blocked = [];
    if (map['blockedUsers'] != null) {
      blocked = List<String>.from(map['blockedUsers']);
    }

    return UserModel(
      id: id,
      name: map['name'] ?? '',
      email: map['email'] ?? '',
      passwordHash: map['passwordHash'] ?? '',
      createdAt: createdAt,
      lastSeen: lastSeen,
      photoUrl: map['photoUrl'] ?? '',
      bio: map['bio'] ?? '',
      isOnline: map['isOnline'] ?? false,
      blockedUsers: blocked,
    );
  }

  factory UserModel.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>? ?? {};
    return UserModel.fromMap(data, doc.id);
  }

  Map<String, dynamic> toMap() {
    return {
      'name': name,
      'email': email,
      'passwordHash': passwordHash,
      'createdAt': createdAt != null
          ? Timestamp.fromDate(createdAt!)
          : FieldValue.serverTimestamp(),
      'lastSeen': lastSeen != null
          ? Timestamp.fromDate(lastSeen!)
          : FieldValue.serverTimestamp(),
      'photoUrl': photoUrl,
      'bio': bio,
      'isOnline': isOnline,
      'blockedUsers': blockedUsers,
    };
  }

  bool hasBlocked(String userId) => blockedUsers.contains(userId);
}
