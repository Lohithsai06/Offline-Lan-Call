import 'package:flutter/material.dart';
import 'dart:async';
import '../services/webrtc_service.dart';
import '../services/signaling_service.dart';

class AudioCallPage extends StatefulWidget {
  final WebRTCService webrtcService;
  final SignalingService signalingService;
  final String peerName;
  final String peerSocketId;

  const AudioCallPage({
    Key? key,
    required this.webrtcService,
    required this.signalingService,
    required this.peerName,
    required this.peerSocketId,
  }) : super(key: key);

  @override
  State<AudioCallPage> createState() => _AudioCallPageState();
}

class _AudioCallPageState extends State<AudioCallPage> {
  bool _isMuted = false;
  Duration _callDuration = Duration.zero;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _startTimer();
    _setupCallEndListener();
    _setupDebugChecks();
  }

  void _setupDebugChecks() {
    // Debug WebRTC state every 5 seconds
    Timer.periodic(const Duration(seconds: 5), (timer) {
      if (mounted) {
        widget.webrtcService.debugAudioInfo();
      } else {
        timer.cancel();
      }
    });

    // Check audio permissions on start
    widget.webrtcService.checkAudioPermissions();
  }

  void _startTimer() {
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      setState(() {
        _callDuration = Duration(seconds: _callDuration.inSeconds + 1);
      });
    });
  }

  void _setupCallEndListener() {
    widget.signalingService.onCallEnded = () {
      if (mounted) {
        _endCall();
      }
    };
  }

  String _formatDuration(Duration duration) {
    String twoDigits(int n) => n.toString().padLeft(2, '0');
    String hours = twoDigits(duration.inHours);
    String minutes = twoDigits(duration.inMinutes.remainder(60));
    String seconds = twoDigits(duration.inSeconds.remainder(60));
    return duration.inHours > 0 ? "$hours:$minutes:$seconds" : "$minutes:$seconds";
  }

  void _toggleMute() {
    setState(() {
      _isMuted = !_isMuted;
    });
    widget.webrtcService.toggleMute(_isMuted);
  }

  void _endCall() async {
    _timer?.cancel();
    widget.signalingService.endCall(widget.peerSocketId);
    await widget.webrtcService.dispose();
    if (mounted) {
      Navigator.of(context).popUntil((route) => route.isFirst);
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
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
              // Header
              Column(
                children: [
                  const Text(
                    'Audio Call',
                    style: TextStyle(
                      fontSize: 20,
                      color: Colors.white70,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    _formatDuration(_callDuration),
                    style: const TextStyle(
                      fontSize: 16,
                      color: Colors.white54,
                    ),
                  ),
                ],
              ),

              // User Avatar and Name
              Column(
                children: [
                  // Animated audio indicator
                  Container(
                    width: 180,
                    height: 180,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: RadialGradient(
                        colors: [
                          const Color(0xFF2F80ED).withOpacity(0.3),
                          const Color(0xFF56CCF2).withOpacity(0.1),
                          Colors.transparent,
                        ],
                      ),
                    ),
                    child: Center(
                      child: CircleAvatar(
                        radius: 70,
                        backgroundColor: const Color(0xFF56CCF2),
                        child: Text(
                          widget.peerName[0].toUpperCase(),
                          style: const TextStyle(
                            fontSize: 56,
                            fontWeight: FontWeight.bold,
                            color: Colors.white,
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 32),
                  Text(
                    widget.peerName,
                    style: const TextStyle(
                      fontSize: 28,
                      fontWeight: FontWeight.bold,
                      color: Colors.white,
                    ),
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    'Connected',
                    style: TextStyle(
                      fontSize: 16,
                      color: Colors.green,
                    ),
                  ),
                ],
              ),

              // Control Buttons
              Column(
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                    children: [
                      // Mute Button
                      Column(
                        children: [
                          FloatingActionButton(
                            heroTag: 'mute',
                            onPressed: _toggleMute,
                            backgroundColor: _isMuted
                                ? Colors.red
                                : Colors.white.withOpacity(0.2),
                            child: Icon(
                              _isMuted ? Icons.mic_off : Icons.mic,
                              size: 28,
                              color: Colors.white,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            _isMuted ? 'Unmute' : 'Mute',
                            style: const TextStyle(
                              color: Colors.white70,
                              fontSize: 14,
                            ),
                          ),
                        ],
                      ),

                      // End Call Button (Larger)
                      Column(
                        children: [
                          SizedBox(
                            width: 70,
                            height: 70,
                            child: FloatingActionButton(
                              heroTag: 'end',
                              onPressed: _endCall,
                              backgroundColor: Colors.red,
                              child: const Icon(
                                Icons.call_end,
                                size: 36,
                              ),
                            ),
                          ),
                          const SizedBox(height: 8),
                          const Text(
                            'End Call',
                            style: TextStyle(
                              color: Colors.white70,
                              fontSize: 14,
                            ),
                          ),
                        ],
                      ),

                      // Speaker Button (Working)
                      Column(
                        children: [
                          FloatingActionButton(
                            heroTag: 'speaker',
                            onPressed: () {
                              // Toggle speaker mode for better audio
                              widget.webrtcService.toggleSpeaker(true);
                            },
                            backgroundColor: Colors.white.withOpacity(0.2),
                            child: const Icon(
                              Icons.volume_up,
                              size: 28,
                              color: Colors.white,
                            ),
                          ),
                          const SizedBox(height: 8),
                          const Text(
                            'Speaker',
                            style: TextStyle(
                              color: Colors.white70,
                              fontSize: 14,
                            ),
                          ),
                        ],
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
