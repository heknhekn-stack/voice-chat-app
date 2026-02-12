import 'package:stream_chat_flutter_core/stream_chat_flutter_core.dart';
import '../config/app_constants.dart';

class ChatService {
  // Singleton pattern
  static final ChatService _instance = ChatService._internal();
  factory ChatService() => _instance;
  ChatService._internal();

  late StreamChatClient _client;
  StreamChatClient get client => _client;
  
  // المستخدم الحالي
  User? currentUser;
  
  // تهيئة الـ Client
  Future<void> init() async {
    _client = StreamChatClient(
      AppConstants.streamApiKey,
      logLevel: Level.INFO, // للـ Debug
    );
  }
  
  // تسجيل الدخول
  Future<void> connectUser({
    required String userId,
    required String userName,
    String? imageUrl,
  }) async {
    currentUser = User(
      id: userId,
      extraData: {
        'name': userName,
        'image': imageUrl ?? '',
      },
    );
    
    // في التطبيق الحقيقي، الـ Token يجب أن يأتي من Backend
    // للـ development، نستخدم dev token
    await _client.connectUser(
      currentUser!,
      _client.devToken(userId).rawValue,
    );
  }
  
  // تسجيل الخروج
  Future<void> disconnectUser() async {
    await _client.disconnectUser();
    currentUser = null;
  }
  
  // إنشاء محادثة جديدة (1-1)
  Future<Channel> createDirectChannel(String otherUserId) async {
    final channel = _client.channel(
      'messaging', // نوع القناة
      extraData: {
        'members': [currentUser!.id, otherUserId],
      },
    );
    
    await channel.watch(); // الاشتراك في الأحداث
    return channel;
  }
  
  // الحصول على قائمة المحادثات للمستخدم الحالي
  Stream<List<Channel>> getChannels() {
    final channelList = _client.channelList(
      filter: Filter.in_('members', [currentUser!.id]),
      sort: [SortOption('last_message_at', direction: SortOption.DESC)],
      limit: 20,
    );
    
    return channelList.stream; // هذا Stream وليس Future
  }
  
  // إرسال رسالة نصية
  Future<Message> sendMessage(Channel channel, String text) async {
    return await channel.sendMessage(Message(text: text));
  }
}