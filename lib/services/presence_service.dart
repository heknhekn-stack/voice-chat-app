import 'package:firebase_database/firebase_database.dart';
import 'package:connectivity_plus/connectivity_plus.dart';
import '../models/user_model.dart';

class PresenceService {
  static final PresenceService _instance = PresenceService._internal();
  factory PresenceService() => _instance;
  PresenceService._internal();

  final FirebaseDatabase _db = FirebaseDatabase.instance;
  final Connectivity _connectivity = Connectivity();
  
  String? _currentUserId;
  DatabaseReference? _presenceRef;
  DatabaseReference? _connectedRef;
  StreamSubscription? _connectivitySub;

  // بدء مراقبة حالة الاتصال
  Future<void> startMonitoring(String userId) async {
    _currentUserId = userId;
    _presenceRef = _db.ref('presence/$userId');
    _connectedRef = _db.ref('.info/connected');

    // الاستماع لحالة اتصال Firebase
    _connectedRef!.onValue.listen((event) {
      final isConnected = event.snapshot.value as bool? ?? false;
      if (isConnected) {
        _setupPresence();
      }
    });

    // مراقبة اتصال الإنترنت
    _connectivitySub = _connectivity.onConnectivityChanged.listen((result) {
      if (result != ConnectivityResult.none) {
        _setupPresence();
      } else {
        _setOfflineStatus();
      }
    });

    // مراقبة دورة حياة التطبيق
    WidgetsBinding.instance.addObserver(
      LifecycleEventHandler(
        onResume: () => _setupPresence(),
        onPause: () => _setOfflineStatus(),
      ),
    );
  }

  void _setupPresence() async {
    if (_presenceRef == null || _currentUserId == null) return;

    try {
      // تعيين الحالة الحالية
      await _presenceRef!.set({
        'online': true,
        'lastOnline': ServerValue.timestamp,
      });

      // عند قطع الاتصال، تعيين offline
      await _presenceRef!.onDisconnect().set({
        'online': false,
        'lastOnline': ServerValue.timestamp,
      });
    } catch (e) {
      print('Error setting up presence: $e');
    }
  }

  Future<void> _setOfflineStatus() async {
    if (_presenceRef == null) return;
    
    try {
      await _presenceRef!.set({
        'online': false,
        'lastOnline': ServerValue.timestamp,
      });
    } catch (e) {
      print('Error setting offline status: $e');
    }
  }

  // الاستماع لحالة مستخدم معين
  Stream<AppUser> getUserPresence(String userId) {
    return _db.ref('presence/$userId').onValue.map((event) {
      final snapshot = event.snapshot;
      if (snapshot.value != null) {
        final data = Map<String, dynamic>.from(snapshot.value as Map);
        return AppUser(
          id: userId,
          name: '', // سيتم تعبئته من قاعدة بيانات المستخدمين
          isOnline: data['online'] ?? false,
          lastOnline: data['lastOnline'] != null
              ? DateTime.fromMillisecondsSinceEpoch(data['lastOnline'])
              : null,
        );
      } else {
        return AppUser(
          id: userId,
          name: '',
          isOnline: false,
          lastOnline: null,
        );
      }
    });
  }

  Future<void> stopMonitoring() async {
    await _setOfflineStatus();
    await _connectivitySub?.cancel();
    _currentUserId = null;
  }
}

// مساعد لإدارة دورة حياة التطبيق
class LifecycleEventHandler extends WidgetsBindingObserver {
  final VoidCallback onResume;
  final VoidCallback onPause;

  LifecycleEventHandler({
    required this.onResume,
    required this.onPause,
  });

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    switch (state) {
      case AppLifecycleState.resumed:
        onResume();
        break;
      case AppLifecycleState.paused:
      case AppLifecycleState.detached:
      case AppLifecycleState.inactive:
        onPause();
        break;
    }
  }
}