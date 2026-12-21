import 'package:flutter/material.dart';
import '../models/group_model.dart';
import '../services/firestore_service.dart';

class GroupProvider extends ChangeNotifier {
  final FirestoreService _firestoreService = FirestoreService();

  bool _isCreating = false;
  String? _errorMessage;

  bool get isCreating => _isCreating;
  String? get errorMessage => _errorMessage;

  Stream<List<GroupModel>> streamUserGroups(String currentUserId) {
    return _firestoreService.streamUserGroups(currentUserId);
  }

  Stream<GroupModel?> streamGroupById(String groupId) {
    return _firestoreService.streamGroupById(groupId);
  }

  Future<GroupModel?> createGroup({
    required String name,
    required String creatorId,
    required List<String> memberIds,
    String photoUrl = '',
  }) async {
    if (name.trim().isEmpty || memberIds.isEmpty) return null;
    _isCreating = true;
    _errorMessage = null;
    notifyListeners();
    try {
      final group = await _firestoreService.createGroup(
        name: name,
        creatorId: creatorId,
        memberIds: memberIds,
        photoUrl: photoUrl,
      );
      _isCreating = false;
      notifyListeners();
      return group;
    } catch (e) {
      _isCreating = false;
      _errorMessage = 'Failed to create group. Please try again.';
      notifyListeners();
      debugPrint('Error creating group: $e');
      return null;
    }
  }

  Future<void> updateGroupInfo({required String groupId, String? name, String? photoUrl}) {
    return _firestoreService.updateGroupInfo(groupId: groupId, name: name, photoUrl: photoUrl);
  }

  Future<void> addMember(String groupId, String userId) {
    return _firestoreService.addGroupMember(groupId, userId);
  }

  Future<void> removeMember(String groupId, String userId) {
    return _firestoreService.removeGroupMember(groupId, userId);
  }
}
