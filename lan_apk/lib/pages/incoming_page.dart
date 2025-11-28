import 'package:flutter/material.dart';
import '../services/signaling_service.dart';
import '../services/webrtc_service.dart';
import 'audio_call_page.dart';
import 'video_call_page.dart';

class IncomingPage extends StatefulWidget {
  final SignalingService signalingService;
  final String callerSocketId;
  final String callerName;
  final String callType;
  final String currentUsername;

  const IncomingPage({
    Key? key,
    required this.signalingService,
    required this.callerSocketId,
    required this.callerName,
    required this.callType,
    required this.currentUsername,
  }) : super(key: key);

  @override
  State<IncomingPage> createState() => _IncomingPageState();
}

class _IncomingPageState extends State<IncomingPage> {
  late WebRTCService _webrtcService;

  @override
  void initState() {
    super.initState();
    _webrtcService = WebRTCService(widget.signalingService);
    _setupSignalingListeners();
  }

  void _setupSignalingListeners() {
    // Listen for incoming offer
    widget.signalingService.onOffer = (callerSocketId, offer) async {
      // Initialize WebRTC
      await _webrtcService.initialize(widget.callType == 'video');

      // Set remote description (offer)
      await _webrtcService.setRemoteDescription(offer);

      // Create and send answer
      final answer = await _webrtcService.createAnswer();
      widget.signalingService.sendAnswer(callerSocketId, answer);
    };

    // Listen for call ended
    widget.signalingService.onCallEnded = () {
      if (mounted) {
        Navigator.pop(context);
      }
    };
  }

  void _acceptCall() async {
    try {
      // Send accept signal
      widget.signalingService.acceptCall(
        widget.callerSocketId,
        widget.currentUsername,
      );

      // Initialize WebRTC for receiving
      if (widget.callType == 'audio') {
        // Use new audio-only method for audio calls
        await _webrtcService.handleIncomingAudioCall();
      } else {
        // Use existing method for video calls (don't touch video)
        await _webrtcService.answerCall(isVideo: true);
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
                  peerName: widget.callerName,
                  peerSocketId: widget.callerSocketId,
                )
              : VideoCallPage(
                  webrtcService: _webrtcService,
                  signalingService: widget.signalingService,
                  peerName: widget.callerName,
                  peerSocketId: widget.callerSocketId,
                ),
        ),
      );
    } catch (e) {
      print('Error accepting call: $e');
      _showSnackBar('Failed to accept call: $e');
    }
  }

  void _showSnackBar(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: Colors.red,
      ),
    );
  }

  void _rejectCall() {
    widget.signalingService.rejectCall(widget.callerSocketId);
    Navigator.pop(context);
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

              // Caller Info
              Column(
                children: [
                  const Text(
                    'Incoming Call',
                    style: TextStyle(
                      fontSize: 24,
                      color: Colors.white70,
                    ),
                  ),
                  const SizedBox(height: 32),
                  CircleAvatar(
                    radius: 80,
                    backgroundColor: const Color(0xFF56CCF2),
                    child: Text(
                      widget.callerName[0].toUpperCase(),
                      style: const TextStyle(
                        fontSize: 60,
                        fontWeight: FontWeight.bold,
                        color: Colors.white,
                      ),
                    ),
                  ),
                  const SizedBox(height: 32),
                  Text(
                    widget.callerName,
                    style: const TextStyle(
                      fontSize: 28,
                      fontWeight: FontWeight.bold,
                      color: Colors.white,
                    ),
                  ),
                  const SizedBox(height: 16),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 20,
                      vertical: 10,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.white.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      widget.callType == 'audio' ? '🎙 Audio Call' : '🎥 Video Call',
                      style: const TextStyle(
                        fontSize: 16,
                        color: Colors.white,
                      ),
                    ),
                  ),
                ],
              ),

              // Action Buttons
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: [
                  // Reject Button
                  Column(
                    children: [
                      FloatingActionButton(
                        heroTag: 'reject',
                        onPressed: _rejectCall,
                        backgroundColor: Colors.red,
                        child: const Icon(
                          Icons.call_end,
                          size: 32,
                        ),
                      ),
                      const SizedBox(height: 12),
                      const Text(
                        'Reject',
                        style: TextStyle(
                          color: Colors.white70,
                          fontSize: 16,
                        ),
                      ),
                    ],
                  ),

                  // Accept Button
                  Column(
                    children: [
                      FloatingActionButton(
                        heroTag: 'accept',
                        onPressed: _acceptCall,
                        backgroundColor: Colors.green,
                        child: const Icon(
                          Icons.call,
                          size: 32,
                        ),
                      ),
                      const SizedBox(height: 12),
                      const Text(
                        'Accept',
                        style: TextStyle(
                          color: Colors.white70,
                          fontSize: 16,
                        ),
                      ),
                    ],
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
