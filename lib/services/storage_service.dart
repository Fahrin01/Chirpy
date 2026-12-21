import 'dart:io';
import 'package:firebase_storage/firebase_storage.dart';

class StorageService {
  final FirebaseStorage _storage = FirebaseStorage.instance;

  /// Uploads a profile picture and returns its download URL.
  Future<String> uploadProfileImage(String userId, File file) async {
    try {
      final ref = _storage.ref().child('profile_pictures/$userId.jpg');
      final task = await ref.putFile(file);
      return await task.ref.getDownloadURL();
    } catch (e) {
      throw Exception('Failed to upload profile picture: $e');
    }
  }

  /// Uploads a group photo and returns its download URL.
  Future<String> uploadGroupImage(String groupId, File file) async {
    try {
      final ref = _storage.ref().child('group_photos/$groupId.jpg');
      final task = await ref.putFile(file);
      return await task.ref.getDownloadURL();
    } catch (e) {
      throw Exception('Failed to upload group photo: $e');
    }
  }

  /// Uploads a chat image and returns its download URL.
  Future<String> uploadChatImage(String chatRoomId, File file) async {
    try {
      final fileName = '${DateTime.now().millisecondsSinceEpoch}.jpg';
      final ref = _storage.ref().child('chat_images/$chatRoomId/$fileName');
      final task = await ref.putFile(file);
      return await task.ref.getDownloadURL();
    } catch (e) {
      throw Exception('Failed to upload image: $e');
    }
  }
}
