import 'package:flutter/material.dart';
import '../services/chat_service.dart';
import '../models/user_model.dart';

class AuthProvider extends ChangeNotifier {
  final ChatService _chatService = ChatService();
  bool _isLoading = false;
  String? _error;
  AppUser? _currentUser;
  
  bool get isLoading => _isLoading;
  String? get error => _error;
  AppUser? get currentUser => _currentUser;
  
  Future<bool> login(String userId, String userName) async {
    _isLoading = true;
    _error = null;
    notifyListeners();
    
    try {
      await _chatService.connectUser(
        userId: userId,
        userName: userName,
      );
      
      _currentUser = AppUser(
        id: userId,
        name: userName,
      );
      
      _isLoading = false;
      notifyListeners();
      return true;
    } catch (e) {
      _isLoading = false;
      _error = e.toString();
      notifyListeners();
      return false;
    }
  }
  
  Future<void> logout() async {
    await _chatService.disconnectUser();
    _currentUser = null;
    notifyListeners();
  }
}