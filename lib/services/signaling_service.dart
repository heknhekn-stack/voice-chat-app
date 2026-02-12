import 'package:web_socket_channel/web_socket_channel.dart';
import 'package:web_socket_channel/status.dart' as status;
import '../config/app_constants.dart';

class SignalingService {
  static final SignalingService _instance = SignalingService._internal();
  factory SignalingService() => _instance;
  SignalingService._internal();

  WebSocketChannel? _channel;
  
  // Streams للأحداث الواردة
  final _onIncomingCallController = StreamController<Map<String, dynamic>>.broadcast();
  Stream<Map<String, dynamic>> get onIncomingCall => _onIncomingCallController.stream;
  
  final _onCallAcceptedController = StreamController<Map<String, dynamic>>.broadcast();
  Stream<Map<String, dynamic>> get onCallAccepted => _onCallAcceptedController.stream;
  
  final _onCallRejectedController = StreamController<Map<String, dynamic>>.broadcast();
  Stream<Map<String, dynamic>> get onCallRejected => _onCallRejectedController.stream;

  // الاتصال بسيرفر WebSocket
  void connect(String userId) {
    _channel = WebSocketChannel.connect(
      Uri.parse('${AppConstants.wsUrl}?userId=$userId'),
    );
    
    _channel!.stream.listen(
      (message) {
        _handleIncomingMessage(message);
      },
      onError: (error) {
        print('WebSocket error: $error');
      },
      onDone: () {
        print('WebSocket disconnected');
      },
    );
  }
  
  void _handleIncomingMessage(String message) {
    try {
      final data = jsonDecode(message);
      switch (data['type']) {
        case 'incoming_call':
          _onIncomingCallController.add(data);
          break;
        case 'call_accepted':
          _onCallAcceptedController.add(data);
          break;
        case 'call_rejected':
          _onCallRejectedController.add(data);
          break;
      }
    } catch (e) {
      print('Error parsing message: $e');
    }
  }
  
  // إرسال إشارة بدء مكالمة
  void sendCallInvite({
    required String fromUserId,
    required String toUserId,
    required String channelName,
  }) {
    final message = jsonEncode({
      'type': 'incoming_call',
      'from': fromUserId,
      'to': toUserId,
      'channel': channelName,
      'timestamp': DateTime.now().toIso8601String(),
    });
    
    _channel?.sink.add(message);
  }
  
  // إرسال قبول المكالمة
  void sendCallAccept({
    required String fromUserId,
    required String toUserId,
    required String channelName,
  }) {
    final message = jsonEncode({
      'type': 'call_accepted',
      'from': fromUserId,
      'to': toUserId,
      'channel': channelName,
    });
    
    _channel?.sink.add(message);
  }
  
  // إرسال رفض المكالمة
  void sendCallReject({
    required String fromUserId,
    required String toUserId,
  }) {
    final message = jsonEncode({
      'type': 'call_rejected',
      'from': fromUserId,
      'to': toUserId,
    });
    
    _channel?.sink.add(message);
  }
  
  void disconnect() {
    _channel?.sink.close(status.goingAway);
    _onIncomingCallController.close();
    _onCallAcceptedController.close();
    _onCallRejectedController.close();
  }
}