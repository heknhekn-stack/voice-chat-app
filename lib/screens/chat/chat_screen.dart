import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:stream_chat_flutter_core/stream_chat_flutter_core.dart';
import '../../providers/chat_provider.dart';
import '../../providers/call_provider.dart';
import '../../services/chat_service.dart';
import 'widgets/message_bubble.dart';
import 'widgets/message_input.dart';
import '../call/active_call_screen.dart';

class ChatScreen extends StatefulWidget {
  final Channel channel;
  
  const ChatScreen({
    Key? key,
    required this.channel,
  }) : super(key: key);

  @override
  State<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen> {
  late final StreamMessageListController _messageController;
  
  @override
  void initState() {
    super.initState();
    
    // تحميل الرسائل
    _messageController = StreamMessageListController(
      channel: widget.channel,
      limit: 30,
    );
  }
  
  @override
  void dispose() {
    _messageController.dispose();
    super.dispose();
  }
  
  @override
  Widget build(BuildContext context) {
    final chatService = ChatService();
    final currentUserId = chatService.currentUser?.id;
    
    return Scaffold(
      appBar: AppBar(
        title: _buildChannelTitle(),
        actions: [
          // زر المكالمة الصوتية
          IconButton(
            icon: const Icon(Icons.call),
            onPressed: () => _startVoiceCall(context),
          ),
        ],
      ),
      body: Column(
        children: [
          // قائمة الرسائل
          Expanded(
            child: StreamBuilder<List<Message>>(
              stream: _messageController.messagesStream,
              builder: (context, snapshot) {
                if (!snapshot.hasData) {
                  return const Center(child: CircularProgressIndicator());
                }
                
                final messages = snapshot.data!;
                
                return ListView.builder(
                  reverse: true,
                  itemCount: messages.length,
                  itemBuilder: (context, index) {
                    final message = messages[index];
                    final isMe = message.user?.id == currentUserId;
                    
                    return MessageBubble(
                      message: message,
                      isMe: isMe,
                    );
                  },
                );
              },
            ),
          ),
          
          // حقل إدخال الرسالة
          MessageInput(
            channel: widget.channel,
          ),
        ],
      ),
    );
  }
  
  Widget _buildChannelTitle() {
    // استخراج اسم الطرف الآخر في المحادثة الفردية
    final otherMember = widget.channel.state?.members
        ?.firstWhere(
          (m) => m.userId != ChatService().currentUser?.id,
        );
        
    final channelName = otherMember?.user?.extraData['name'] ?? 
                       widget.channel.name ?? 
                       'محادثة';
    
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(channelName),
        const SizedBox(height: 2),
        // حالة الاتصال (أونلاين/أوفلاين)
        StreamBuilder<bool>(
          stream: null, // سيتم إضافته لاحقاً مع User Presence
          builder: (context, snapshot) {
            return Text(
              snapshot.data == true ? 'متصل' : 'غير متصل',
              style: const TextStyle(
                fontSize: 12,
                color: Colors.green,
              ),
            );
          },
        ),
      ],
    );
  }
  
  Future<void> _startVoiceCall(BuildContext context) async {
    final callProvider = Provider.of<CallProvider>(context, listen: false);
    final otherMember = widget.channel.state?.members
        ?.firstWhere((m) => m.userId != ChatService().currentUser?.id);
    
    final channelName = 'call_${widget.channel.id}';
    
    // بدء المكالمة
    await callProvider.startCall(channelName);
    
    // إرسال إشعار WebSocket للطرف الآخر
    final signalingService = SignalingService();
    signalingService.sendCallInvite(
      fromUserId: ChatService().currentUser!.id,
      toUserId: otherMember!.userId!,
      channelName: channelName,
    );
    
    // الانتقال لشاشة المكالمة
    if (mounted) {
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (context) => ActiveCallScreen(
            channelName: channelName,
            calleeName: otherMember.user?.extraData['name'] ?? 'المستخدم',
          ),
        ),
      );
    }
  }
}