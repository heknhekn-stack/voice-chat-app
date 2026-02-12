import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../providers/call_provider.dart';
import 'active_call_screen.dart';

class IncomingCallScreen extends StatelessWidget {
  final String callerName;
  final String? callerAvatar;
  final String channelName;
  final String callerId;

  const IncomingCallScreen({
    Key? key,
    required this.callerName,
    this.callerAvatar,
    required this.channelName,
    required this.callerId,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black87,
      body: SafeArea(
        child: Column(
          children: [
            const SizedBox(height: 60),
            // معلومات المتصل
            const Text(
              'مكالمة واردة',
              style: TextStyle(
                color: Colors.white70,
                fontSize: 16,
              ),
            ),
            const SizedBox(height: 20),
            CircleAvatar(
              radius: 60,
              backgroundColor: Colors.grey[800],
              backgroundImage: callerAvatar != null
                  ? NetworkImage(callerAvatar!)
                  : null,
              child: callerAvatar == null
                  ? Text(
                      callerName[0].toUpperCase(),
                      style: const TextStyle(
                        fontSize: 40,
                        color: Colors.white,
                      ),
                    )
                  : null,
            ),
            const SizedBox(height: 20),
            Text(
              callerName,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 28,
                fontWeight: FontWeight.bold,
              ),
            ),
            const Text(
              'يدعوك لمكالمة صوتية',
              style: TextStyle(
                color: Colors.white70,
                fontSize: 16,
              ),
            ),
            const Spacer(),
            // أزرار الرد والرفض
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: [
                _buildActionButton(
                  context,
                  icon: Icons.call_end,
                  label: 'رفض',
                  color: Colors.red,
                  onTap: () {
                    final callProvider = Provider.of<CallProvider>(
                      context,
                      listen: false,
                    );
                    callProvider.rejectCall();
                    Navigator.pop(context);
                  },
                ),
                _buildActionButton(
                  context,
                  icon: Icons.call,
                  label: 'قبول',
                  color: Colors.green,
                  onTap: () async {
                    final callProvider = Provider.of<CallProvider>(
                      context,
                      listen: false,
                    );
                    
                    await callProvider.acceptCall();
                    
                    Navigator.pushReplacement(
                      context,
                      MaterialPageRoute(
                        builder: (context) => ActiveCallScreen(
                          channelName: channelName,
                          calleeName: callerName,
                        ),
                      ),
                    );
                  },
                ),
              ],
            ),
            const SizedBox(height: 40),
          ],
        ),
      ),
    );
  }

  Widget _buildActionButton(
    BuildContext context, {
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
            radius: 35,
            backgroundColor: color.withOpacity(0.2),
            child: Icon(
              icon,
              color: color,
              size: 35,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            label,
            style: const TextStyle(
              color: Colors.white70,
              fontSize: 14,
            ),
          ),
        ],
      ),
    );
  }
}