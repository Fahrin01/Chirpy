import 'package:flutter/material.dart';
import '../models/user_model.dart';
import '../services/firestore_service.dart';

class UserProvider extends ChangeNotifier {
  final FirestoreService _firestoreService = FirestoreService();

  List<UserModel> _allUsers = [];
  List<UserModel> _filteredUsers = [];
  bool _isLoading = false;
  String _searchQuery = '';

  List<UserModel> get users => _filteredUsers;
  bool get isLoading => _isLoading;
  String get searchQuery => _searchQuery;

  Stream<List<UserModel>> streamUsers(String currentUserId) {
    return _firestoreService.streamUsers().map((userList) {
      return userList.where((u) => u.id != currentUserId).toList();
    });
  }

  void updateSearchQuery(String query, String currentUserId) {
    _searchQuery = query;
    _applyFilter(currentUserId);
  }

  void setAllUsers(List<UserModel> users, String currentUserId) {
    _allUsers = users.where((u) => u.id != currentUserId).toList();
    _applyFilter(currentUserId);
  }

  void _applyFilter(String currentUserId) {
    if (_searchQuery.trim().isEmpty) {
      _filteredUsers = List.from(_allUsers);
    } else {
      final q = _searchQuery.trim().toLowerCase();
      _filteredUsers = _allUsers.where((u) {
        return u.name.toLowerCase().contains(q) || u.email.toLowerCase().contains(q);
      }).toList();
    }
    notifyListeners();
  }

  Future<void> fetchUsers(String currentUserId) async {
    _isLoading = true;
    notifyListeners();
    try {
      final list = await _firestoreService.getUsersOnce();
      setAllUsers(list, currentUserId);
    } catch (e) {
      debugPrint('Error fetching users: $e');
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> updateProfile({
    required String userId,
    String? name,
    String? bio,
    String? photoUrl,
  }) async {
    await _firestoreService.updateUserProfile(
      userId: userId,
      name: name,
      bio: bio,
      photoUrl: photoUrl,
    );
  }

  Future<void> blockUser(String currentUserId, String targetUserId) {
    return _firestoreService.blockUser(currentUserId, targetUserId);
  }

  Future<void> unblockUser(String currentUserId, String targetUserId) {
    return _firestoreService.unblockUser(currentUserId, targetUserId);
  }
}
