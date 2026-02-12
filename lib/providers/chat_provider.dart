import 'package:flutter/material.dart';
import 'package:stream_chat_flutter_core/stream_chat_flutter_core.dart';
import '../services/chat_service.dart';
import '../models/user_model.dart';

class ChatProvider extends ChangeNotifier {
  final ChatService _chatService = ChatService();
  List<Channel> _channels = [];
  bool _isLoading = false;
  String? _error;
  Channel? _currentChannel;
  List<Message> _currentMessages = [];

  List<Channel> get channels => _channels;
  bool get isLoading => _isLoading;
  String? get error => _error;
  Channel? get currentChannel => _currentChannel;
  List<Message> get currentMessages => _currentMessages;

  // تحميل قائمة المحادثات
  Future<void> loadChannels() async {
    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      _chatService.getChannels().listen((channels) {
        _channels = channels;
        _isLoading = false;
        notifyListeners();
      });
    } catch (e) {
      _isLoading = false;
      _error = e.toString();
      notifyListeners();
    }
  }

  // إنشاء محادثة جديدة
  Future<Channel?> createDirectChat(String otherUserId) async {
    try {
      final channel = await _chatService.createDirectChannel(otherUserId);
      await loadChannels(); // تحديث القائمة
      return channel;
    } catch (e) {
      _error = e.toString();
      notifyListeners();
      return null;
    }
  }

  // تعيين المحادثة الحالية
  void setCurrentChannel(Channel channel) {
    _currentChannel = channel;
    _loadMessagesForChannel(channel);
    notifyListeners();
  }

  // تحميل رسائل المحادثة
  void _loadMessagesForChannel(Channel channel) {
    channel.messagesStream.listen((messages) {
      _currentMessages = messages.reversed.toList();
      notifyListeners();
    });
  }

  // إرسال رسالة
  Future<void> sendMessage(String text) async {
    if (_currentChannel == null) return;
    
    try {
      await _chatService.sendMessage(_currentChannel!, text);
    } catch (e) {
      _error = e.toString();
      notifyListeners();
    }
  }

  // مسح الأخطاء
  void clearError() {
    _error = null;
    notifyListeners();
  }
}