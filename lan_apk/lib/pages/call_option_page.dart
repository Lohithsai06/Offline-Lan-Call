import 'package:flutter/material.dart';
import '../services/signaling_service.dart';
import 'calling_page.dart';

class CallOptionPage extends StatelessWidget {
  final SignalingService signalingService;
  final Map<String, dynamic> targetUser;
  final String currentUsername;

  const CallOptionPage({
    Key? key,
    required this.signalingService,
    required this.targetUser,
    required this.currentUsername,
  }) : super(key: key);

  void _initiateCall(BuildContext context, String callType) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => CallingPage(
          signalingService: signalingService,
          targetUser: targetUser,
          callType: callType,
          currentUsername: currentUsername,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('Call ${targetUser['username']}'),
        backgroundColor: const Color(0xFF2F80ED),
        elevation: 0,
      ),
      body: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            // User Avatar
            CircleAvatar(
              radius: 60,
              backgroundColor: const Color(0xFF56CCF2),
              child: Text(
                targetUser['username'][0].toUpperCase(),
                style: const TextStyle(
                  fontSize: 48,
                  fontWeight: FontWeight.bold,
                  color: Colors.white,
                ),
              ),
            ),
            const SizedBox(height: 24),

            // User Name
            Text(
              targetUser['username'],
              style: const TextStyle(
                fontSize: 28,
                fontWeight: FontWeight.bold,
                color: Color(0xFF2F80ED),
              ),
            ),
            const SizedBox(height: 8),
            const Text(
              'Choose call type',
              style: TextStyle(
                fontSize: 16,
                color: Colors.grey,
              ),
            ),
            const SizedBox(height: 48),

            // Audio Call Button
            SizedBox(
              width: double.infinity,
              height: 120,
              child: ElevatedButton(
                onPressed: () => _initiateCall(context, 'audio'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF2F80ED),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(20),
                  ),
                ),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: const [
                    Icon(
                      Icons.phone,
                      size: 48,
                      color: Colors.white,
                    ),
                    SizedBox(height: 8),
                    Text(
                      'Audio Call',
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                        color: Colors.white,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 24),

            // Video Call Button
            SizedBox(
              width: double.infinity,
              height: 120,
              child: ElevatedButton(
                onPressed: () => _initiateCall(context, 'video'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF56CCF2),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(20),
                  ),
                ),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: const [
                    Icon(
                      Icons.videocam,
                      size: 48,
                      color: Colors.white,
                    ),
                    SizedBox(height: 8),
                    Text(
                      'Video Call',
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                        color: Colors.white,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
