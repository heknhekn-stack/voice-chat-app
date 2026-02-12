import 'dart:async';
import 'package:flutter/material.dart';
import '../services/call_service.dart';
import '../services/signaling_service.dart';
import '../models/call_model.dart';
import '../config/app_constants.dart';

class CallProvider extends ChangeNotifier {
  final CallService _callService = CallService();
  final SignalingService _signalingService = SignalingService();
  
  // حالة المكالمة
  bool _isInCall = false;
  bool _isMuted = false;
  bool _isSpeakerOn = false;
  int? _remoteUid;
  String? _currentChannel;
  String? _callerName;
  String? _callerId;
  String? _callerAvatar;
  CallStatus _callStatus = CallStatus.idle;
  final Duration _callDuration = Duration.zero;
  Timer? _callTimer;
  
  // Streams
  StreamSubscription? _incomingCallSub;
  StreamSubscription? _callAcceptedSub;
  StreamSubscription? _callRejectedSub;

  // Getters
  bool get isInCall => _isInCall;
  bool get isMuted => _isMuted;
  bool get isSpeakerOn => _isSpeakerOn;
  int? get remoteUid => _remoteUid;
  String? get currentChannel => _currentChannel;
  String? get callerName => _callerName;
  CallStatus get callStatus => _callStatus;
  Duration get callDuration => _callDuration;

  CallProvider() {
    _init();
  }

  void _init() {
    // استماع للمكالمات الواردة
    _incomingCallSub = _signalingService.onIncomingCall.listen((data) {
      _handleIncomingCall(data);
    });

    // استماع لقبول المكالمة
    _callAcceptedSub = _signalingService.onCallAccepted.listen((data) {
      _handleCallAccepted(data);
    });

    // استماع لرفض المكالمة
    _callRejectedSub = _signalingService.onCallRejected.listen((data) {
      _handleCallRejected(data);
    });
  }

  void _handleIncomingCall(Map<String, dynamic> data) {
    _callStatus = CallStatus.incoming;
    _currentChannel = data['channel'];
    _callerId = data['from'];
    _callerName = data['callerName'] ?? 'مستخدم';
    _callerAvatar = data['callerAvatar'];
    notifyListeners();
  }

  void _handleCallAccepted(Map<String, dynamic> data) {
    _callStatus = CallStatus.active;
    notifyListeners();
  }

  void _handleCallRejected(Map<String, dynamic> data) {
    _callStatus = CallStatus.rejected;
    _cleanupCall();
    notifyListeners();
  }

  // بدء مكالمة
  Future<void> startCall({
    required String channelName,
    required String calleeId,
    required String calleeName,
    String? calleeAvatar,
  }) async {
    try {
      _callStatus = CallStatus.outgoing;
      _currentChannel = channelName;
      notifyListeners();

      await _callService.startCall(channelName);
      
      // إرسال إشارة للطرف الآخر
      _signalingService.sendCallInvite(
        fromUserId: AppConstants.currentUserId, // يجب تعيينه من AuthProvider
        toUserId: calleeId,
        channelName: channelName,
        callerName: AppConstants.currentUserName,
        callerAvatar: AppConstants.currentUserAvatar,
      );

      _startCallTimer();
      _isInCall = true;
      _callStatus = CallStatus.active;
      notifyListeners();
    } catch (e) {
      print('Error starting call: $e');
      _callStatus = CallStatus.ended;
      notifyListeners();
    }
  }

  // قبول مكالمة
  Future<void> acceptCall() async {
    if (_currentChannel == null) return;
    
    try {
      await _callService.acceptCall(_currentChannel!);
      _signalingService.sendCallAccept(
        fromUserId: AppConstants.currentUserId,
        toUserId: _callerId!,
        channelName: _currentChannel!,
      );
      
      _startCallTimer();
      _isInCall = true;
      _callStatus = CallStatus.active;
      notifyListeners();
    } catch (e) {
      print('Error accepting call: $e');
    }
  }

  // رفض مكالمة
  Future<void> rejectCall() async {
    if (_callerId == null) return;
    
    _signalingService.sendCallReject(
      fromUserId: AppConstants.currentUserId,
      toUserId: _callerId!,
    );
    
    _callStatus = CallStatus.rejected;
    _cleanupCall();
    notifyListeners();
  }

  // إنهاء مكالمة
  Future<void> endCall() async {
    await _callService.endCall();
    _cleanupCall();
    _callStatus = CallStatus.ended;
    notifyListeners();
  }

  // كتم/فك كتم المايكروفون
  Future<void> toggleMute() async {
    await _callService.toggleMute();
    _isMuted = !_isMuted;
    notifyListeners();
  }

  // تبديل السماعة
  Future<void> toggleSpeaker() async {
    await _callService.toggleSpeakerphone();
    _isSpeakerOn = !_isSpeakerOn;
    notifyListeners();
  }

  void _startCallTimer() {
    _callTimer?.cancel();
    _callTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      // تحديث مؤقت المكالمة
      notifyListeners();
    });
  }

  void _cleanupCall() {
    _isInCall = false;
    _currentChannel = null;
    _remoteUid = null;
    _callerId = null;
    _callerName = null;
    _callTimer?.cancel();
    _callTimer = null;
  }

  @override
  void dispose() {
    _incomingCallSub?.cancel();
    _callAcceptedSub?.cancel();
    _callRejectedSub?.cancel();
    _callTimer?.cancel();
    _callService.dispose();
    _signalingService.disconnect();
    super.dispose();
  }
}