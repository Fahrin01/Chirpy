import 'dart:convert';
import 'package:crypto/crypto.dart';
import 'package:flutter/material.dart';
import '../models/user_model.dart';
import '../services/firestore_service.dart';

class AuthProvider extends ChangeNotifier {
  final FirestoreService _firestoreService = FirestoreService();

  UserModel? _currentUser;
  bool _isLoading = false;
  String? _errorMessage;

  UserModel? get currentUser => _currentUser;
  bool get isLoading => _isLoading;
  bool get isLoggedIn => _currentUser != null;
  String? get errorMessage => _errorMessage;

  String _hashPassword(String password) {
    final bytes = utf8.encode(password);
    final digest = sha256.convert(bytes);
    return digest.toString();
  }

  void clearError() {
    _errorMessage = null;
    notifyListeners();
  }

  /// Refreshes the currently logged in user's data from Firestore
  /// (used after profile edits so the whole app reflects changes instantly).
  Future<void> refreshCurrentUser() async {
    if (_currentUser == null) return;
    final updated = await _firestoreService.getUserById(_currentUser!.id);
    if (updated != null) {
      _currentUser = updated;
      notifyListeners();
    }
  }

  Future<bool> register({
    required String name,
    required String email,
    required String password,
  }) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final hashedPassword = _hashPassword(password);
      final user = await _firestoreService.registerUser(
        name: name,
        email: email,
        passwordHash: hashedPassword,
      );
      _currentUser = user;
      _isLoading = false;
      notifyListeners();
      return true;
    } catch (e) {
      _isLoading = false;
      _errorMessage = e.toString().replaceAll('Exception: ', '');
      notifyListeners();
      return false;
    }
  }

  Future<bool> login({
    required String email,
    required String password,
  }) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final hashedPassword = _hashPassword(password);
      final user = await _firestoreService.loginUser(
        email: email,
        passwordHash: hashedPassword,
      );

      if (user == null) {
        _errorMessage = 'Invalid email or password.';
        _isLoading = false;
        notifyListeners();
        return false;
      }

      _currentUser = user;
      _isLoading = false;
      notifyListeners();
      return true;
    } catch (e) {
      _isLoading = false;
      _errorMessage = e.toString().replaceAll('Exception: ', '');
      notifyListeners();
      return false;
    }
  }

  void logout() {
    if (_currentUser != null) {
      _firestoreService.setOnlineStatus(_currentUser!.id, false);
    }
    _currentUser = null;
    _errorMessage = null;
    notifyListeners();
  }
}
