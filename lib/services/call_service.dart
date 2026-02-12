import 'dart:async';
import 'package:agora_rtc_engine/agora_rtc_engine.dart';
import 'package:permission_handler/permission_handler.dart';
import '../config/app_constants.dart';

class CallService {
  static final CallService _instance = CallService._internal();
  factory CallService() => _instance;
  CallService._internal();

  late RtcEngine _engine;
  bool _isInitialized = false;
  
  // حالة المكالمة
  bool _isInCall = false;
  String? _currentChannel;
  int? _remoteUid;
  int? _localUid;
  
  // Streams للإشعارات
  final _callStateController = StreamController<bool>.broadcast();
  Stream<bool> get onCallStateChanged => _callStateController.stream;
  
  final _remoteUserJoinedController = StreamController<int>.broadcast();
  Stream<int> get onRemoteUserJoined => _remoteUserJoinedController.stream;
  
  final _remoteUserLeftController = StreamController<int>.broadcast();
  Stream<int> get onRemoteUserLeft => _remoteUserLeftController.stream;
  
  bool get isInCall => _isInCall;
  int? get remoteUid => _remoteUid;
  
  // تهيئة Agora
  Future<void> init() async {
    if (_isInitialized) return;
    
    // طلب إذن المايكروفون أولاً
    await [Permission.microphone].request();
    
    // إنشاء引擎
    _engine = createAgoraRtcEngine();
    await _engine.initialize(const RtcEngineContext(
      appId: AppConstants.agoraAppId,
      channelProfile: ChannelProfileType.channelProfileLiveBroadcasting,
    ));
    
    // إعداد الـ Event Handlers
    _engine.registerEventHandler(
      RtcEngineEventHandler(
        onJoinChannelSuccess: (connection, elapsed) {
          _localUid = connection.localUid;
          _isInCall = true;
          _currentChannel = connection.channelId;
          _callStateController.add(true);
        },
        onUserJoined: (connection, remoteUid, elapsed) {
          _remoteUid = remoteUid;
          _remoteUserJoinedController.add(remoteUid);
        },
        onUserOffline: (connection, remoteUid, reason) {
          _remoteUid = null;
          _remoteUserLeftController.add(remoteUid);
        },
        onError: (err, msg) {
          print('Agora Error: $err, $msg');
        },
      ),
    );
    
    _isInitialized = true;
  }
  
  // بدء مكالمة (إنشاء غرفة والانضمام إليها)
  Future<void> startCall(String channelName) async {
    if (!_isInitialized) await init();
    
    await _engine.joinChannel(
      token: '', // في وضع الـ testing بدون token
      channelId: channelName,
      uid: 0, // 0 يعني يختار UID عشوائي
      options: const ChannelMediaOptions(
        autoSubscribeAudio: true,
        publishMicrophoneTrack: true,
        clientRoleType: ClientRoleType.clientRoleBroadcaster,
      ),
    );
  }
  
  // قبول مكالمة واردة
  Future<void> acceptCall(String channelName) async {
    await startCall(channelName);
  }
  
  // رفض مكالمة (إرسال إشارة رفض عبر WebSocket)
  Future<void> rejectCall(String callerId) async {
    // سيتم تنفيذه لاحقاً في الـ Signaling Service
  }
  
  // إنهاء المكالمة
  Future<void> endCall() async {
    await _engine.leaveChannel();
    _isInCall = false;
    _currentChannel = null;
    _remoteUid = null;
    _callStateController.add(false);
  }
  
  // كتم/فك كتم المايكروفون
  Future<void> toggleMute() async {
    if (_engine != null) {
      final isMuted = await _engine.isMicrophoneMute();
      await _engine.muteLocalAudioStream(!isMuted);
    }
  }
  
  // التبديل بين سماعة الأذن ومكبر الصوت
  Future<void> toggleSpeakerphone() async {
    if (_engine != null) {
      final isEnabled = await _engine.isSpeakerphoneEnabled();
      await _engine.setEnableSpeakerphone(!isEnabled);
    }
  }
  
  // تنظيف الموارد
  Future<void> dispose() async {
    if (_isInCall) {
      await endCall();
    }
    await _engine.release();
    await _callStateController.close();
    await _remoteUserJoinedController.close();
    await _remoteUserLeftController.close();
    _isInitialized = false;
  }
}