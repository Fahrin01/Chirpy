import 'package:flutter/material.dart';
import '../models/chat_model.dart';
import '../models/user_model.dart';
import '../services/firestore_service.dart';

class ChatProvider extends ChangeNotifier {
  final FirestoreService _firestoreService = FirestoreService();
  final Map<String, UserModel> _userCache = {};

  ChatModel? _currentChatRoom;
  bool _isLoading = false;

  ChatModel? get currentChatRoom => _currentChatRoom;
  bool get isLoading => _isLoading;

  Stream<List<ChatModel>> streamUserChats(String currentUserId) {
    return _firestoreService.streamUserChats(currentUserId);
  }

  Future<ChatModel?> openOrCreateChatRoom({
    required String currentUserId,
    required String targetUserId,
  }) async {
    _isLoading = true;
    notifyListeners();
    try {
      final chatRoom = await _firestoreService.getOrCreateChatRoom(
        currentUserId: currentUserId,
        targetUserId: targetUserId,
      );
      _currentChatRoom = chatRoom;
      _isLoading = false;
      notifyListeners();
      return chatRoom;
    } catch (e) {
      _isLoading = false;
      notifyListeners();
      debugPrint('Error getting or creating chat room: $e');
      return null;
    }
  }

  Future<UserModel?> getUserDetails(String userId, {bool forceRefresh = false}) async {
    if (!forceRefresh && _userCache.containsKey(userId)) {
      return _userCache[userId];
    }
    final user = await _firestoreService.getUserById(userId);
    if (user != null) {
      _userCache[userId] = user;
    }
    return user;
  }
}
