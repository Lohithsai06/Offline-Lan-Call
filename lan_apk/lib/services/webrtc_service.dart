import 'dart:developer';
import 'package:flutter_webrtc/flutter_webrtc.dart';
import 'signaling_service.dart';

class WebRTCService {
  final SignalingService signalingService;
  
  RTCPeerConnection? _peerConnection;
  MediaStream? localStream;
  MediaStream? remoteStream;
  
  // CRITICAL: Audio renderers for audio-only calls
  RTCVideoRenderer localAudioRenderer = RTCVideoRenderer();
  RTCVideoRenderer remoteAudioRenderer = RTCVideoRenderer();
  
  // Buffer ICE candidates until remote description is set
  final List<RTCIceCandidate> _iceCandidateBuffer = [];
  bool _remoteDescriptionSet = false;
  
  // Callback for remote stream
  Function(MediaStream)? onRemoteStream;
  Function(String)? onConnectionStateChanged;

  // LAN-only configuration - empty ICE servers array
  final Map<String, dynamic> _configuration = {
    'iceServers': [], // Empty for LAN-only calling
    'sdpSemantics': 'unified-plan',
  };

    // ENHANCED AUDIO-OPTIMIZED Media constraints - ECHO & NOISE SUPPRESSION
    final Map<String, dynamic> _audioConstraints = {
      'audio': {
        // Core WebRTC audio processing (cross-platform)
        'echoCancellation': true,           // Remove acoustic echo
        'noiseSuppression': true,           // Reduce background noise
        'autoGainControl': true,            // Automatic volume control
        
        // Google-enhanced algorithms (Android optimization)
        'googEchoCancellation': true,       // Advanced echo cancellation
        'googAutoGainControl': true,        // Enhanced AGC
        'googNoiseSuppression': true,       // Advanced noise suppression
        'googHighpassFilter': true,         // Remove low-frequency noise
        'googTypingNoiseDetection': true,   // Suppress keyboard sounds
        'googAudioMirroring': false,        // Prevent audio loopback
        
        // Audio quality settings
        'sampleRate': 48000,                // High quality audio
        'channelCount': 1,                  // Mono for calls (reduces bandwidth)
        'volume': 1.0,                      // Full volume
        'latency': 0.01,                    // Low latency (10ms)
      },
      'video': false,
    };

    final Map<String, dynamic> _videoConstraints = {
      'audio': {
        // SAME enhanced audio settings for video calls
        'echoCancellation': true,           // Remove acoustic echo
        'noiseSuppression': true,           // Reduce background noise
        'autoGainControl': true,            // Automatic volume control
        
        // Google-enhanced algorithms (Android optimization)
        'googEchoCancellation': true,       // Advanced echo cancellation
        'googAutoGainControl': true,        // Enhanced AGC
        'googNoiseSuppression': true,       // Advanced noise suppression
        'googHighpassFilter': true,         // Remove low-frequency noise
        'googTypingNoiseDetection': true,   // Suppress keyboard sounds
        'googAudioMirroring': false,        // Prevent audio loopback
        
        // Audio quality settings
        'sampleRate': 48000,                // High quality audio
        'channelCount': 1,                  // Mono for calls
        'volume': 1.0,                      // Full volume
        'latency': 0.01,                    // Low latency (10ms)
      },
      'video': {
        'facingMode': 'user',
        'width': 640,
        'height': 480,
        'frameRate': 30,
      },
    };  WebRTCService(this.signalingService) {
    _setupSignalingListeners();
  }

  // Initialize audio renderers (CRITICAL for audio-only calls)
  Future<void> initializeAudioRenderers() async {
    await localAudioRenderer.initialize();
    await remoteAudioRenderer.initialize();
    log('🔊 Audio renderers initialized for audio-only calls');
  }

  void _setupSignalingListeners() {
    // Listen for offer
    signalingService.onOffer = (callerSocketId, offer) async {
      log('📥 Received offer - checking for audio...');
      log('📄 Offer SDP contains audio: ${offer['sdp'].toString().contains("m=audio")}');
      
      try {
        RTCSessionDescription offerDesc = RTCSessionDescription(
          offer['sdp'],
          offer['type'],
        );

        await _peerConnection!.setRemoteDescription(offerDesc);
        _remoteDescriptionSet = true;
        log('✅ Remote description set from offer');

        await _flushIceCandidateBuffer();

        // Create answer
        RTCSessionDescription answer = await _peerConnection!.createAnswer();
        
        // Log SDP to verify audio is included in answer
        log('📄 Answer SDP contains audio: ${answer.sdp!.contains("m=audio")}');
        
        await _peerConnection!.setLocalDescription(answer);
        log('✅ Local description set: ${answer.type}');

        signalingService.sendAnswerToPeer(answer.toMap());
      } catch (e) {
        log('❌ Handle offer error: $e');
      }
    };

    // Listen for answer
    signalingService.onAnswer = (receiverSocketId, answer) async {
      log('📥 Received answer - checking for audio...');
      log('📄 Answer SDP contains audio: ${answer['sdp'].toString().contains("m=audio")}');
      
      try {
        RTCSessionDescription answerDesc = RTCSessionDescription(
          answer['sdp'],
          answer['type'],
        );

        await _peerConnection!.setRemoteDescription(answerDesc);
        _remoteDescriptionSet = true;
        log('✅ Remote description set from answer');

        await _flushIceCandidateBuffer();
        
        // Enable speaker after connection established
        _enableSpeakerMode();
      } catch (e) {
        log('❌ Handle answer error: $e');
      }
    };

    // Listen for ICE candidates
    signalingService.onIceCandidate = (senderSocketId, candidate) async {
      log('Received ICE candidate');
      try {
        RTCIceCandidate iceCandidate = RTCIceCandidate(
          candidate['candidate'],
          candidate['sdpMid'],
          candidate['sdpMLineIndex'],
        );

        if (_remoteDescriptionSet) {
          await _peerConnection!.addCandidate(iceCandidate);
          log('ICE candidate added immediately');
        } else {
          _iceCandidateBuffer.add(iceCandidate);
          log('ICE candidate buffered (${_iceCandidateBuffer.length} total)');
        }
      } catch (e) {
        log('Handle ICE candidate error: $e');
      }
    };
  }

  Future<void> _flushIceCandidateBuffer() async {
    log('Flushing ${_iceCandidateBuffer.length} buffered ICE candidates');
    for (var candidate in _iceCandidateBuffer) {
      try {
        await _peerConnection!.addCandidate(candidate);
        log('Buffered ICE candidate added');
      } catch (e) {
        log('Error adding buffered candidate: $e');
      }
    }
    _iceCandidateBuffer.clear();
  }

  // Initialize WebRTC
  Future<void> initialize(bool isVideo) async {
    try {
      // Get user media FIRST
      log('Getting user media with constraints: ${isVideo ? _videoConstraints : _audioConstraints}');
      localStream = await navigator.mediaDevices.getUserMedia(
        isVideo ? _videoConstraints : _audioConstraints,
      );
      
      // CRITICAL: Verify audio tracks are present and enabled
      final audioTracks = localStream!.getAudioTracks();
      log('🎤 Local audio tracks: ${audioTracks.length}');
      
      if (audioTracks.isEmpty) {
        throw Exception('No audio tracks obtained from getUserMedia');
      }
      
      // Ensure all audio tracks are enabled
      for (var track in audioTracks) {
        track.enabled = true;
        log('🎤 Audio track enabled: ${track.id} - ${track.kind} - enabled: ${track.enabled}');
      }

      log('Local stream obtained - tracks: ${localStream!.getAudioTracks().length} audio, ${localStream!.getVideoTracks().length} video');

      // Create peer connection
      _peerConnection = await createPeerConnection(_configuration);
      log('PeerConnection created with config: $_configuration');

      // Setup connection state monitoring
      _peerConnection!.onConnectionState = (state) {
        log('Connection State: $state');
        onConnectionStateChanged?.call(state.toString());
      };

      _peerConnection!.onIceConnectionState = (state) {
        log('ICE Connection State: $state');
      };

      _peerConnection!.onSignalingState = (state) {
        log('Signaling State: $state');
      };

      // Add local stream to peer connection BEFORE creating offer
      for (var track in localStream!.getTracks()) {
        await _peerConnection!.addTrack(track, localStream!);
        log('Added track to peer connection: ${track.kind} - ${track.id}');
      }

      // AUDIO-FOCUSED: Enhanced onTrack handler
      _peerConnection!.onTrack = (RTCTrackEvent event) {
        log('📥 onTrack fired - streams: ${event.streams.length}, track: ${event.track.kind}');
        
        if (event.streams.isNotEmpty) {
          remoteStream = event.streams[0];
          
          // Log all received tracks
          final remoteAudioTracks = remoteStream!.getAudioTracks();
          final remoteVideoTracks = remoteStream!.getVideoTracks();
          
          log('📥 Remote stream received:');
          log('   🎤 Audio tracks: ${remoteAudioTracks.length}');
          log('   🎥 Video tracks: ${remoteVideoTracks.length}');
          
          // CRITICAL: Ensure remote audio tracks are enabled
          for (var track in remoteAudioTracks) {
            track.enabled = true;
            log('🔊 Remote audio track enabled: ${track.id} - enabled: ${track.enabled}');
          }
          
          // CRITICAL: For audio-only calls, attach to audio renderer
          if (remoteVideoTracks.isEmpty && remoteAudioTracks.isNotEmpty) {
            remoteAudioRenderer.srcObject = remoteStream;
            log('🔊 Audio-only: Remote stream attached to audio renderer');
          }
          
          // Enable speaker mode for mobile devices
          _enableSpeakerMode();
          
          if (onRemoteStream != null) {
            onRemoteStream!(remoteStream!);
          }
        }
      };

      // Listen for ICE candidates
      _peerConnection!.onIceCandidate = (RTCIceCandidate candidate) {
        if (candidate.candidate != null) {
          log('Generated ICE candidate: ${candidate.candidate}');
          // Send to the current peer, NOT to ourselves
          signalingService.sendIceCandidateToPeer({
            'candidate': candidate.candidate,
            'sdpMid': candidate.sdpMid,
            'sdpMLineIndex': candidate.sdpMLineIndex,
          });
        }
      };
    } catch (e) {
      log('Initialize WebRTC error: $e');
      throw e;
    }
  }

  // Make call (caller flow)
  Future<void> makeCall({required bool isVideo}) async {
    try {
      await initialize(isVideo);
      
      // Configure audio mode based on call type (speaker for video, earpiece for audio)
      await _configureAudioModeForCall(isVideo: isVideo);
      _currentSpeakerState = isVideo; // Track speakerphone state
      
      // Verify audio processing is active
      await _verifyAudioProcessing();
      
      log('📞 Creating offer with enhanced audio processing...');
      RTCSessionDescription offer = await _peerConnection!.createOffer();
      
      // Log SDP to verify audio is included
      log('📄 Offer SDP contains audio: ${offer.sdp!.contains("m=audio")}');
      
      await _peerConnection!.setLocalDescription(offer);
      log('✅ Local description set: ${offer.type}');

      // Send offer to peer
      signalingService.sendOfferToPeer(offer.toMap());
    } catch (e) {
      log('Make call error: $e');
      throw e;
    }
  }

  // Answer call (receiver flow)
  Future<void> answerCall({required bool isVideo}) async {
    try {
      await initialize(isVideo);
      
      // Configure audio mode based on call type
      await _configureAudioModeForCall(isVideo: isVideo);
      _currentSpeakerState = isVideo; // Track speakerphone state
      
      // Verify audio processing is active
      await _verifyAudioProcessing();
      
      log('Ready to receive offer for answer with enhanced audio processing');
    } catch (e) {
      log('Answer call setup error: $e');
      throw e;
    }
  }

  // FIXED: Start Audio-Only Call (NEW METHOD) with ECHO/NOISE SUPPRESSION
  Future<void> startAudioCall() async {
    try {
      log('🎤 Starting AUDIO-ONLY call with enhanced audio processing...');
      
      // Initialize audio renderers first
      await initializeAudioRenderers();
      
      // Get audio-only media with enhanced constraints
      localStream = await navigator.mediaDevices.getUserMedia(_audioConstraints);
      
      // Verify audio tracks
      final audioTracks = localStream!.getAudioTracks();
      log('🎤 Local audio tracks obtained: ${audioTracks.length}');
      
      if (audioTracks.isEmpty) {
        throw Exception('Failed to get audio tracks for audio call');
      }
      
      // Configure audio mode for audio-only call (earpiece to prevent echo)
      await _configureAudioModeForCall(isVideo: false);
      _currentSpeakerState = false; // Track that we're using earpiece
      
      // Verify audio processing is enabled
      await _verifyAudioProcessing();
      
      // Enable all audio tracks
      for (var track in audioTracks) {
        track.enabled = true;
        log('🎤 Audio track enabled: ${track.id}');
      }
      
      // CRITICAL: Attach local stream to audio renderer
      localAudioRenderer.srcObject = localStream;
      
      // Create peer connection
      await _createPeerConnection();
      
      // Add tracks BEFORE creating offer
      for (var track in localStream!.getTracks()) {
        await _peerConnection!.addTrack(track, localStream!);
        log('➕ Added ${track.kind} track to peer connection');
      }
      
      // Enable speakerphone mode for audio calls
      await _enableAudioCallMode();
      
      // Create and send offer
      await _createAndSendAudioOffer();
      
    } catch (e) {
      log('❌ Start audio call error: $e');
      throw e;
    }
  }

  // FIXED: Handle Incoming Audio Call (NEW METHOD) with ECHO/NOISE SUPPRESSION
  Future<void> handleIncomingAudioCall() async {
    try {
      log('📞 Handling incoming AUDIO-ONLY call with enhanced audio processing...');
      
      // Initialize audio renderers first
      await initializeAudioRenderers();
      
      // Get audio-only media with enhanced constraints
      localStream = await navigator.mediaDevices.getUserMedia(_audioConstraints);
      
      // Configure audio mode for audio-only call (earpiece to prevent echo)
      await _configureAudioModeForCall(isVideo: false);
      _currentSpeakerState = false; // Track that we're using earpiece
      
      // Verify and enable audio tracks
      final audioTracks = localStream!.getAudioTracks();
      log('🎤 Local audio tracks for incoming call: ${audioTracks.length}');
      
      for (var track in audioTracks) {
        track.enabled = true;
        log('🎤 Incoming call audio track enabled: ${track.id}');
      }
      
      // Verify audio processing is enabled
      await _verifyAudioProcessing();
      
      // CRITICAL: Attach to audio renderer
      localAudioRenderer.srcObject = localStream;
      
      // Create peer connection
      await _createPeerConnection();
      
      // Add tracks BEFORE receiving offer
      for (var track in localStream!.getTracks()) {
        await _peerConnection!.addTrack(track, localStream!);
        log('➕ Added ${track.kind} track for incoming call');
      }
      
      // Enable audio call mode
      await _enableAudioCallMode();
      
      log('✅ Ready to receive offer for audio-only call');
      
    } catch (e) {
      log('❌ Handle incoming audio call error: $e');
      throw e;
    }
  }

  // Create offer (caller) - legacy method
  Future<Map<String, dynamic>> createOffer() async {
    RTCSessionDescription description = await _peerConnection!.createOffer();
    await _peerConnection!.setLocalDescription(description);

    return {
      'sdp': description.sdp,
      'type': description.type,
    };
  }

  // Create answer (receiver)
  Future<Map<String, dynamic>> createAnswer() async {
    RTCSessionDescription description = await _peerConnection!.createAnswer();
    await _peerConnection!.setLocalDescription(description);

    return {
      'sdp': description.sdp,
      'type': description.type,
    };
  }

  // Set remote description (for receiver when receiving offer)
  Future<void> setRemoteDescription(Map<String, dynamic> description) async {
    await _peerConnection!.setRemoteDescription(
      RTCSessionDescription(description['sdp'], description['type']),
    );
  }

  // Toggle mute
  void toggleMute(bool isMuted) {
    if (localStream != null) {
      localStream!.getAudioTracks().forEach((track) {
        track.enabled = !isMuted;
      });
    }
  }

  // Toggle camera (video only)
  void toggleCamera(bool isCameraOff) {
    if (localStream != null) {
      localStream!.getVideoTracks().forEach((track) {
        track.enabled = !isCameraOff;
      });
    }
  }

  // Switch camera (front/back)
  Future<void> switchCamera() async {
    if (localStream != null) {
      final videoTrack = localStream!.getVideoTracks()[0];
      await Helper.switchCamera(videoTrack);
    }
  }

  // ✅ ENHANCED: Configure audio mode to minimize echo and noise
  Future<void> _configureAudioModeForCall({required bool isVideo}) async {
    try {
      if (isVideo) {
        // Video calls: Use speakerphone for hands-free experience
        await Helper.setSpeakerphoneOn(true);
        log('🔊 Video call: Speakerphone ENABLED (WebRTC AEC will handle echo)');
      } else {
        // Audio calls: Use earpiece to minimize acoustic coupling
        await Helper.setSpeakerphoneOn(false);
        log('📞 Audio call: Earpiece mode (Speakerphone DISABLED to prevent echo)');
      }
      
    } catch (e) {
      log('❌ Error configuring audio mode: $e');
      // Continue even if audio mode setting fails
    }
  }

  // ✅ ENHANCED: Verify audio processing is active
  Future<void> _verifyAudioProcessing() async {
    try {
      if (localStream != null && localStream!.getAudioTracks().isNotEmpty) {
        final audioTrack = localStream!.getAudioTracks().first;
        
        // Apply enhanced constraints to ensure processing is active
        await audioTrack.applyConstraints({
          'echoCancellation': true,
          'noiseSuppression': true,
          'autoGainControl': true,
        });
        
        log('✅ Audio processing verification:');
        log('   - Echo Cancellation: ENABLED');
        log('   - Noise Suppression: ENABLED');
        log('   - Auto Gain Control: ENABLED');
        log('   - Track ID: ${audioTrack.id}');
        log('   - Track enabled: ${audioTrack.enabled}');
      }
    } catch (e) {
      log('⚠️ Audio processing verification error: $e');
    }
  }

  // Track current speakerphone state
  bool _currentSpeakerState = false;

  // ✅ Toggle speakerphone during active call
  Future<void> toggleSpeakerphone() async {
    try {
      // Toggle the current state
      _currentSpeakerState = !_currentSpeakerState;
      
      // Apply the new speakerphone setting
      await Helper.setSpeakerphoneOn(_currentSpeakerState);
      
      log('🔊 Speakerphone toggled: ${_currentSpeakerState ? 'ON' : 'OFF'}');
      
      // Note: WebRTC AEC should handle echo in both modes
      if (_currentSpeakerState) {
        log('   WebRTC Echo Cancellation will handle speaker-to-mic coupling');
      } else {
        log('   Earpiece mode - minimal acoustic coupling');
      }
      
    } catch (e) {
      log('❌ Error toggling speakerphone: $e');
    }
  }

  // Check permissions
  Future<void> checkPermissions() async {
    try {
      // Test getUserMedia with audio only
      var stream = await navigator.mediaDevices.getUserMedia({'audio': true});
      log('✅ Audio permission granted - tracks: ${stream.getAudioTracks().length}');
      stream.getTracks().forEach((track) => track.stop());
      
      // Test getUserMedia with video
      stream = await navigator.mediaDevices.getUserMedia({'audio': true, 'video': true});
      log('✅ Camera permission granted - tracks: ${stream.getVideoTracks().length}');
      stream.getTracks().forEach((track) => track.stop());
    } catch (e) {
      log('❌ Permission error: $e');
    }
  }

  // Create peer connection (shared method)
  Future<void> _createPeerConnection() async {
    _peerConnection = await createPeerConnection(_configuration);
    log('🔗 PeerConnection created');

    // Setup connection state monitoring
    _peerConnection!.onConnectionState = (state) {
      log('🔗 Connection State: $state');
      onConnectionStateChanged?.call(state.toString());
    };

    _peerConnection!.onIceConnectionState = (state) {
      log('🧊 ICE Connection State: $state');
    };

    // ENHANCED onTrack for audio-only calls
    _peerConnection!.onTrack = (RTCTrackEvent event) {
      log('📥 onTrack fired: ${event.track.kind} - streams: ${event.streams.length}');
      
      if (event.streams.isNotEmpty) {
        remoteStream = event.streams[0];
        
        final audioTracks = remoteStream!.getAudioTracks();
        final videoTracks = remoteStream!.getVideoTracks();
        
        log('📥 Remote stream: ${audioTracks.length} audio, ${videoTracks.length} video tracks');
        
        // CRITICAL: Enable remote audio tracks
        for (var track in audioTracks) {
          track.enabled = true;
          log('🔊 Remote audio track ENABLED: ${track.id}');
        }
        
        // CRITICAL: Attach remote stream to audio renderer for audio-only calls
        if (videoTracks.isEmpty && audioTracks.isNotEmpty) {
          remoteAudioRenderer.srcObject = remoteStream;
          log('🔊 Remote AUDIO stream attached to audio renderer');
        }
        
        // Enable speaker mode
        _enableSpeakerMode();
        
        if (onRemoteStream != null) {
          onRemoteStream!(remoteStream!);
        }
      }
    };

    // ICE candidate handler
    _peerConnection!.onIceCandidate = (candidate) {
      if (candidate.candidate != null) {
        log('🧊 ICE candidate generated');
        signalingService.sendIceCandidateToPeer({
          'candidate': candidate.candidate,
          'sdpMid': candidate.sdpMid,
          'sdpMLineIndex': candidate.sdpMLineIndex,
        });
      }
    };
  }

  // Enable audio call mode (speakerphone, communication mode)
  Future<void> _enableAudioCallMode() async {
    try {
      // Enable speakerphone for audio calls
      await Helper.setSpeakerphoneOn(true);
      log('🔊 Speakerphone enabled for audio call');
    } catch (e) {
      log('⚠️ Audio call mode setup warning: $e');
    }
  }

  // Create and send offer with SDP verification
  Future<void> _createAndSendAudioOffer() async {
    RTCSessionDescription offer = await _peerConnection!.createOffer();
    
    // VERIFY SDP contains audio
    bool hasAudio = offer.sdp!.contains('m=audio');
    bool hasSendRecv = offer.sdp!.contains('a=sendrecv');
    
    log('📄 Audio Offer SDP verification:');
    log('   Contains m=audio: $hasAudio');
    log('   Contains a=sendrecv: $hasSendRecv');
    
    if (!hasAudio) {
      throw Exception('Offer SDP missing audio media line');
    }
    
    await _peerConnection!.setLocalDescription(offer);
    log('✅ Local description set for audio call');
    
    signalingService.sendOfferToPeer(offer.toMap());
  }

  // Enable speaker mode for better audio on mobile
  Future<void> _enableSpeakerMode() async {
    try {
      // Enable speaker phone mode
      await Helper.setSpeakerphoneOn(true);
      log('🔊 Speaker mode enabled');
    } catch (e) {
      log('⚠️ Could not enable speaker mode: $e');
    }
  }

  // Audio debugging helper
  Future<void> debugAudioInfo() async {
    if (localStream != null) {
      final audioTracks = localStream!.getAudioTracks();
      log('🎤 LOCAL AUDIO DEBUG:');
      log('   Tracks: ${audioTracks.length}');
      for (var track in audioTracks) {
        log('   - ${track.id}: enabled=${track.enabled}, muted=${track.muted}');
      }
    }
    
    if (remoteStream != null) {
      final audioTracks = remoteStream!.getAudioTracks();
      log('🔊 REMOTE AUDIO DEBUG:');
      log('   Tracks: ${audioTracks.length}');
      for (var track in audioTracks) {
        log('   - ${track.id}: enabled=${track.enabled}, muted=${track.muted}');
      }
    }

    if (_peerConnection != null) {
      log('🔗 CONNECTION DEBUG:');
      log('   Connection State: ${_peerConnection!.connectionState}');
      log('   ICE State: ${_peerConnection!.iceConnectionState}');
      log('   Signaling State: ${_peerConnection!.signalingState}');
    }
  }

  // Debug track information (legacy)
  void debugTrackInfo() {
    if (localStream != null) {
      log('📤 Local tracks: ${localStream!.getAudioTracks().length} audio, ${localStream!.getVideoTracks().length} video');
      for (var track in localStream!.getTracks()) {
        log('  - ${track.kind}: ${track.enabled ? "enabled" : "disabled"} (${track.id})');
      }
    }
    
    if (remoteStream != null) {
      log('📥 Remote tracks: ${remoteStream!.getAudioTracks().length} audio, ${remoteStream!.getVideoTracks().length} video');
      for (var track in remoteStream!.getTracks()) {
        log('  - ${track.kind}: ${track.enabled ? "enabled" : "disabled"} (${track.id})');
      }
    }

    if (_peerConnection != null) {
      log('🔗 Connection State: ${_peerConnection!.connectionState}');
      log('🧊 ICE Connection State: ${_peerConnection!.iceConnectionState}');
      log('📡 Signaling State: ${_peerConnection!.signalingState}');
    }
  }

  // Audio permission check
  Future<void> checkAudioPermissions() async {
    try {
      var stream = await navigator.mediaDevices.getUserMedia({'audio': true});
      final audioTracks = stream.getAudioTracks();
      log('✅ Audio permission granted - tracks: ${audioTracks.length}');
      stream.getTracks().forEach((track) => track.stop());
    } catch (e) {
      log('❌ Audio permission error: $e');
      throw Exception('Microphone permission required for calls');
    }
  }

  // Toggle speaker mode
  Future<void> toggleSpeaker(bool speakerOn) async {
    try {
      await Helper.setSpeakerphoneOn(speakerOn);
      log('🔊 Speaker ${speakerOn ? "enabled" : "disabled"}');
    } catch (e) {
      log('❌ Speaker toggle error: $e');
    }
  }

  // Dispose
  Future<void> dispose() async {
    log('Disposing WebRTC service');
    
    localStream?.getTracks().forEach((track) {
      track.stop();
    });
    await localStream?.dispose();
    
    remoteStream?.getTracks().forEach((track) {
      track.stop();
    });
    await remoteStream?.dispose();
    
    await _peerConnection?.close();
    await _peerConnection?.dispose();
    
    // Clean up audio renderers
    await localAudioRenderer.dispose();
    await remoteAudioRenderer.dispose();
    
    _iceCandidateBuffer.clear();
    _remoteDescriptionSet = false;
    
    localStream = null;
    remoteStream = null;
    _peerConnection = null;
  }
}
