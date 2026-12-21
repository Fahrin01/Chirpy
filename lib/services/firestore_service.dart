import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/user_model.dart';
import '../models/chat_model.dart';
import '../models/message_model.dart';
import '../models/group_model.dart';

class FirestoreService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  static String generateChatRoomId(String userId1, String userId2) {
    final sortedIds = [userId1, userId2]..sort();
    return '${sortedIds[0]}_${sortedIds[1]}';
  }

  // ============================================================
  // USER OPERATIONS
  // ============================================================

  Future<UserModel> registerUser({
    required String name,
    required String email,
    required String passwordHash,
  }) async {
    final existing = await _firestore
        .collection('users')
        .where('email', isEqualTo: email.trim().toLowerCase())
        .get();

    if (existing.docs.isNotEmpty) {
      throw Exception('An account with this email already exists.');
    }

    final docRef = _firestore.collection('users').doc();
    final now = DateTime.now();
    final user = UserModel(
      id: docRef.id,
      name: name.trim(),
      email: email.trim().toLowerCase(),
      passwordHash: passwordHash,
      createdAt: now,
      lastSeen: now,
      isOnline: true,
    );

    await docRef.set({
      'name': user.name,
      'email': user.email,
      'passwordHash': user.passwordHash,
      'createdAt': FieldValue.serverTimestamp(),
      'lastSeen': FieldValue.serverTimestamp(),
      'photoUrl': '',
      'bio': '',
      'isOnline': true,
      'blockedUsers': [],
    });

    return user;
  }

  Future<UserModel?> loginUser({
    required String email,
    required String passwordHash,
  }) async {
    final query = await _firestore
        .collection('users')
        .where('email', isEqualTo: email.trim().toLowerCase())
        .where('passwordHash', isEqualTo: passwordHash)
        .limit(1)
        .get();

    if (query.docs.isEmpty) return null;

    final userDoc = query.docs.first;
    await userDoc.reference.update({
      'lastSeen': FieldValue.serverTimestamp(),
      'isOnline': true,
    });

    return UserModel.fromFirestore(userDoc);
  }

  Future<void> setOnlineStatus(String userId, bool isOnline) async {
    try {
      await _firestore.collection('users').doc(userId).update({
        'isOnline': isOnline,
        'lastSeen': FieldValue.serverTimestamp(),
      });
    } catch (_) {}
  }

  Future<void> updateLastSeen(String userId) async {
    try {
      await _firestore.collection('users').doc(userId).update({
        'lastSeen': FieldValue.serverTimestamp(),
      });
    } catch (_) {}
  }

  Future<void> updateUserProfile({
    required String userId,
    String? name,
    String? bio,
    String? photoUrl,
  }) async {
    final data = <String, dynamic>{};
    if (name != null) data['name'] = name.trim();
    if (bio != null) data['bio'] = bio.trim();
    if (photoUrl != null) data['photoUrl'] = photoUrl;
    if (data.isEmpty) return;
    await _firestore.collection('users').doc(userId).update(data);
  }

  Future<UserModel?> getUserById(String userId) async {
    final doc = await _firestore.collection('users').doc(userId).get();
    if (!doc.exists) return null;
    return UserModel.fromFirestore(doc);
  }

  Stream<List<UserModel>> streamUsers() {
    return _firestore.collection('users').snapshots().map((snapshot) {
      return snapshot.docs.map((doc) => UserModel.fromFirestore(doc)).toList();
    });
  }

  Future<List<UserModel>> getUsersOnce() async {
    final snapshot = await _firestore.collection('users').get();
    return snapshot.docs.map((doc) => UserModel.fromFirestore(doc)).toList();
  }

  Stream<UserModel?> streamUserById(String userId) {
    return _firestore.collection('users').doc(userId).snapshots().map((doc) {
      if (!doc.exists) return null;
      return UserModel.fromFirestore(doc);
    });
  }

  // --- BLOCK / UNBLOCK ---

  Future<void> blockUser(String currentUserId, String targetUserId) async {
    await _firestore.collection('users').doc(currentUserId).update({
      'blockedUsers': FieldValue.arrayUnion([targetUserId]),
    });
  }

  Future<void> unblockUser(String currentUserId, String targetUserId) async {
    await _firestore.collection('users').doc(currentUserId).update({
      'blockedUsers': FieldValue.arrayRemove([targetUserId]),
    });
  }

  // ============================================================
  // 1-TO-1 CHAT OPERATIONS
  // ============================================================

  Future<ChatModel> getOrCreateChatRoom({
    required String currentUserId,
    required String targetUserId,
  }) async {
    final chatRoomId = generateChatRoomId(currentUserId, targetUserId);
    final docRef = _firestore.collection('chats').doc(chatRoomId);
    final docSnap = await docRef.get();

    if (docSnap.exists) {
      return ChatModel.fromFirestore(docSnap);
    } else {
      await docRef.set({
        'participants': [currentUserId, targetUserId],
        'createdAt': FieldValue.serverTimestamp(),
        'lastMessage': '',
        'lastMessageAt': FieldValue.serverTimestamp(),
        'lastMessageSenderId': '',
      });
      final updatedDoc = await docRef.get();
      return ChatModel.fromFirestore(updatedDoc);
    }
  }

  Stream<List<ChatModel>> streamUserChats(String currentUserId) {
    return _firestore
        .collection('chats')
        .where('participants', arrayContains: currentUserId)
        .snapshots()
        .map((snapshot) {
      final chats = snapshot.docs.map((doc) => ChatModel.fromFirestore(doc)).toList();
      chats.sort((a, b) {
        if (a.lastMessageAt == null && b.lastMessageAt == null) return 0;
        if (a.lastMessageAt == null) return 1;
        if (b.lastMessageAt == null) return -1;
        return b.lastMessageAt!.compareTo(a.lastMessageAt!);
      });
      return chats;
    });
  }

  // ============================================================
  // MESSAGE OPERATIONS (shared helpers for both 1-1 chats & groups)
  // ============================================================

  CollectionReference<Map<String, dynamic>> _messagesRef(String roomId, {required bool isGroup}) {
    final collection = isGroup ? 'groups' : 'chats';
    return _firestore.collection(collection).doc(roomId).collection('messages');
  }

  Future<void> sendMessage({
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
    if (messageText.trim().isEmpty && imageUrl.isEmpty) return;

    final batch = _firestore.batch();
    final messageRef = _messagesRef(chatRoomId, isGroup: isGroup).doc();

    batch.set(messageRef, {
      'senderId': senderId,
      'receiverId': receiverId,
      'message': messageText.trim(),
      'timestamp': FieldValue.serverTimestamp(),
      'messageType': messageType,
      'imageUrl': imageUrl,
      'status': 'sent',
      'seenBy': isGroup ? [senderId] : [],
      'replyToMessageId': replyToMessageId,
      'replyToText': replyToText,
      'replyToSenderName': replyToSenderName,
      'reactions': {},
      'isDeleted': false,
    });

    final previewText = messageType == 'image' ? '📷 Photo' : messageText.trim();
    final roomRef = _firestore.collection(isGroup ? 'groups' : 'chats').doc(chatRoomId);

    if (isGroup) {
      batch.update(roomRef, {
        'lastMessage': previewText,
        'lastMessageAt': FieldValue.serverTimestamp(),
        'lastMessageSenderName': groupSenderName ?? '',
      });
    } else {
      batch.update(roomRef, {
        'lastMessage': previewText,
        'lastMessageAt': FieldValue.serverTimestamp(),
        'lastMessageSenderId': senderId,
      });
    }

    await batch.commit();
    await updateLastSeen(senderId);
  }

  Stream<List<MessageModel>> streamMessages(String chatRoomId, {bool isGroup = false}) {
    return _messagesRef(chatRoomId, isGroup: isGroup)
        .orderBy('timestamp', descending: false)
        .snapshots()
        .map((snapshot) {
      return snapshot.docs.map((doc) => MessageModel.fromFirestore(doc)).toList();
    });
  }

  /// Marks all messages sent TO [currentUserId] in a 1-1 chat as seen.
  Future<void> markMessagesAsSeen(String chatRoomId, String currentUserId) async {
    try {
      final unseen = await _messagesRef(chatRoomId, isGroup: false)
          .where('receiverId', isEqualTo: currentUserId)
          .where('status', isNotEqualTo: 'seen')
          .get();

      if (unseen.docs.isEmpty) return;

      final batch = _firestore.batch();
      for (final doc in unseen.docs) {
        batch.update(doc.reference, {'status': 'seen'});
      }
      await batch.commit();
    } catch (_) {}
  }

  /// Marks a group message as seen by [currentUserId].
  Future<void> markGroupMessageSeen(String groupId, String messageId, String currentUserId) async {
    try {
      await _messagesRef(groupId, isGroup: true).doc(messageId).update({
        'seenBy': FieldValue.arrayUnion([currentUserId]),
      });
    } catch (_) {}
  }

  Future<void> toggleReaction({
    required String roomId,
    required String messageId,
    required String userId,
    required String emoji,
    bool isGroup = false,
  }) async {
    final ref = _messagesRef(roomId, isGroup: isGroup).doc(messageId);
    final doc = await ref.get();
    if (!doc.exists) return;

    final data = doc.data() as Map<String, dynamic>;
    final reactions = Map<String, String>.from(data['reactions'] ?? {});

    if (reactions[userId] == emoji) {
      reactions.remove(userId); // tap same emoji again to remove
    } else {
      reactions[userId] = emoji;
    }

    await ref.update({'reactions': reactions});
  }

  Future<void> deleteMessageForEveryone({
    required String roomId,
    required String messageId,
    bool isGroup = false,
  }) async {
    await _messagesRef(roomId, isGroup: isGroup).doc(messageId).update({
      'isDeleted': true,
      'message': 'This message was deleted',
      'imageUrl': '',
      'reactions': {},
    });
  }

  // ============================================================
  // GROUP CHAT OPERATIONS
  // ============================================================

  Future<GroupModel> createGroup({
    required String name,
    required String creatorId,
    required List<String> memberIds,
    String photoUrl = '',
  }) async {
    final docRef = _firestore.collection('groups').doc();
    final allMembers = {...memberIds, creatorId}.toList();

    await docRef.set({
      'name': name.trim(),
      'photoUrl': photoUrl,
      'members': allMembers,
      'admins': [creatorId],
      'createdAt': FieldValue.serverTimestamp(),
      'lastMessage': '',
      'lastMessageAt': FieldValue.serverTimestamp(),
      'lastMessageSenderName': '',
    });

    final doc = await docRef.get();
    return GroupModel.fromFirestore(doc);
  }

  Stream<List<GroupModel>> streamUserGroups(String currentUserId) {
    return _firestore
        .collection('groups')
        .where('members', arrayContains: currentUserId)
        .snapshots()
        .map((snapshot) {
      final groups = snapshot.docs.map((doc) => GroupModel.fromFirestore(doc)).toList();
      groups.sort((a, b) {
        if (a.lastMessageAt == null && b.lastMessageAt == null) return 0;
        if (a.lastMessageAt == null) return 1;
        if (b.lastMessageAt == null) return -1;
        return b.lastMessageAt!.compareTo(a.lastMessageAt!);
      });
      return groups;
    });
  }

  Stream<GroupModel?> streamGroupById(String groupId) {
    return _firestore.collection('groups').doc(groupId).snapshots().map((doc) {
      if (!doc.exists) return null;
      return GroupModel.fromFirestore(doc);
    });
  }

  Future<void> updateGroupInfo({
    required String groupId,
    String? name,
    String? photoUrl,
  }) async {
    final data = <String, dynamic>{};
    if (name != null) data['name'] = name.trim();
    if (photoUrl != null) data['photoUrl'] = photoUrl;
    if (data.isEmpty) return;
    await _firestore.collection('groups').doc(groupId).update(data);
  }

  Future<void> addGroupMember(String groupId, String userId) async {
    await _firestore.collection('groups').doc(groupId).update({
      'members': FieldValue.arrayUnion([userId]),
    });
  }

  Future<void> removeGroupMember(String groupId, String userId) async {
    await _firestore.collection('groups').doc(groupId).update({
      'members': FieldValue.arrayRemove([userId]),
      'admins': FieldValue.arrayRemove([userId]),
    });
  }
}
