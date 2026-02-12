import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../providers/call_provider.dart';
import '../../providers/auth_provider.dart';

class ActiveCallScreen extends StatelessWidget {
  final String channelName;
  final String calleeName;
  
  const ActiveCallScreen({
    Key? key,
    required this.channelName,
    required this.calleeName,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black87,
      body: Consumer2<CallProvider, AuthProvider>(
        builder: (context, callProvider, authProvider, child) {
          return SafeArea(
            child: Column(
              children: [
                // الترويسة
                Padding(
                  padding: const EdgeInsets.all(20.0),
                  child: Text(
                    'في مكالمة مع $calleeName',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                
                // الصورة الرمزية (Avatar)
                Expanded(
                  child: Center(
                    child: CircleAvatar(
                      radius: 80,
                      backgroundColor: Colors.grey[800],
                      child: const Icon(
                        Icons.person,
                        size: 80,
                        color: Colors.white70,
                      ),
                    ),
                  ),
                ),
                
                // مؤقت المكالمة
                Text(
                  _formatDuration(callProvider.callDuration),
                  style: const TextStyle(
                    color: Colors.white70,
                    fontSize: 16,
                  ),
                ),
                const SizedBox(height: 40),
                
                // أزرار التحكم
                Container(
                  padding: const EdgeInsets.symmetric(vertical: 20),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                    children: [
                      _buildControlButton(
                        icon: callProvider.isMuted
                            ? Icons.mic_off
                            : Icons.mic,
                        label: callProvider.isMuted ? 'كتم' : 'تكلم',
                        color: callProvider.isMuted
                            ? Colors.orange
                            : Colors.white70,
                        onTap: () => callProvider.toggleMute(),
                      ),
                      _buildControlButton(
                        icon: callProvider.isSpeakerOn
                            ? Icons.volume_up
                            : Icons.volume_off,
                        label: callProvider.isSpeakerOn
                            ? 'سماعة' : 'خاص',
                        color: callProvider.isSpeakerOn
                            ? Colors.blue
                            : Colors.white70,
                        onTap: () => callProvider.toggleSpeaker(),
                      ),
                      _buildControlButton(
                        icon: Icons.call_end,
                        label: 'إنهاء',
                        color: Colors.red,
                        onTap: () {
                          callProvider.endCall();
                          Navigator.pop(context);
                        },
                      ),
                    ],
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
  
  Widget _buildControlButton({
    required IconData icon,
    required String label,
    required Color color,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Column(
        children: [
          CircleAvatar(
            radius: 30,
            backgroundColor: color.withOpacity(0.2),
            child: Icon(icon, color: color, size: 30),
          ),
          const SizedBox(height: 8),
          Text(
            label,
            style: TextStyle(color: Colors.white70, fontSize: 12),
          ),
        ],
      ),
    );
  }
  
  String _formatDuration(Duration duration) {
    String twoDigits(int n) => n.toString().padLeft(2, '0');
    final minutes = twoDigits(duration.inMinutes.remainder(60));
    final seconds = twoDigits(duration.inSeconds.remainder(60));
    return "$minutes:$seconds";
  }
}