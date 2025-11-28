import 'package:flutter/material.dart';
import 'dart:developer';
import '../services/signaling_service.dart';
import '../services/webrtc_service.dart';
import 'audio_call_page.dart';
import 'video_call_page.dart';

class CallingPage extends StatefulWidget {
  final SignalingService signalingService;
  final Map<String, dynamic> targetUser;
  final String callType;
  final String currentUsername;

  const CallingPage({
    Key? key,
    required this.signalingService,
    required this.targetUser,
    required this.callType,
    required this.currentUsername,
  }) : super(key: key);

  @override
  State<CallingPage> createState() => _CallingPageState();
}

class _CallingPageState extends State<CallingPage> {
  late WebRTCService _webrtcService;

  @override
  void initState() {
    super.initState();
    _webrtcService = WebRTCService(widget.signalingService);
    _initiateCall();
    _setupCallListeners();
  }

  void _initiateCall() async {
    // Send call request

    // Send call request
    widget.signalingService.sendCallRequest(
      widget.targetUser['socketId'],
      widget.currentUsername,
      widget.callType,
    );
  }

  void _setupCallListeners() {
    // Listen for call accepted
    widget.signalingService.onCallAccepted = (receiverSocketId, receiverName) async {
      if (!mounted) return;

      try {
        if (widget.callType == 'audio') {
          // Use new audio-only method for audio calls
          await _webrtcService.startAudioCall();
        } else {
          // Use existing method for video calls (don't touch video)
          await _webrtcService.makeCall(isVideo: true);
        }

        // Navigate to call page
        if (!mounted) return;
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(
            builder: (context) => widget.callType == 'audio'
                ? AudioCallPage(
                    webrtcService: _webrtcService,
                    signalingService: widget.signalingService,
                    peerName: receiverName,
                    peerSocketId: receiverSocketId,
                  )
                : VideoCallPage(
                    webrtcService: _webrtcService,
                    signalingService: widget.signalingService,
                    peerName: receiverName,
                    peerSocketId: receiverSocketId,
                  ),
          ),
        );
      } catch (e) {
        log('Error setting up call: $e');
        _showSnackBar('Failed to start call: $e');
      }
    };

    // Listen for call rejected
    widget.signalingService.onCallRejected = () {
      if (!mounted) return;
      _showSnackBar('Call was rejected');
      Navigator.pop(context);
    };

    // Listen for call ended
    widget.signalingService.onCallEnded = () {
      if (!mounted) return;
      Navigator.pop(context);
    };
  }

  void _cancelCall() {
    widget.signalingService.endCall(widget.targetUser['socketId']);
    Navigator.pop(context);
  }

  void _showSnackBar(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: Colors.red,
      ),
    );
  }

  @override
  void dispose() {
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF1E1E1E),
      body: SafeArea(
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.all(32),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const SizedBox(height: 40),

              // User Info
              Column(
                children: [
                  CircleAvatar(
                    radius: 80,
                    backgroundColor: const Color(0xFF56CCF2),
                    child: Text(
                      widget.targetUser['username'][0].toUpperCase(),
                      style: const TextStyle(
                        fontSize: 60,
                        fontWeight: FontWeight.bold,
                        color: Colors.white,
                      ),
                    ),
                  ),
                  const SizedBox(height: 32),
                  Text(
                    widget.targetUser['username'],
                    style: const TextStyle(
                      fontSize: 28,
                      fontWeight: FontWeight.bold,
                      color: Colors.white,
                    ),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    'Calling...',
                    style: TextStyle(
                      fontSize: 18,
                      color: Colors.grey[400],
                    ),
                  ),
                  const SizedBox(height: 24),

                  // Calling animation
                  SizedBox(
                    width: 40,
                    height: 40,
                    child: CircularProgressIndicator(
                      strokeWidth: 3,
                      valueColor: AlwaysStoppedAnimation<Color>(
                        Colors.grey[400]!,
                      ),
                    ),
                  ),
                ],
              ),

              // Cancel Button
              Column(
                children: [
                  Text(
                    widget.callType == 'audio' ? '🎙 Audio Call' : '🎥 Video Call',
                    style: TextStyle(
                      fontSize: 16,
                      color: Colors.grey[400],
                    ),
                  ),
                  const SizedBox(height: 24),
                  FloatingActionButton(
                    onPressed: _cancelCall,
                    backgroundColor: Colors.red,
                    child: const Icon(
                      Icons.call_end,
                      size: 32,
                    ),
                  ),
                  const SizedBox(height: 12),
                  const Text(
                    'Cancel',
                    style: TextStyle(
                      color: Colors.white70,
                      fontSize: 16,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
