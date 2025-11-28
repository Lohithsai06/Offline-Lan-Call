import 'dart:async';
import 'package:socket_io_client/socket_io_client.dart' as IO;

class SignalingService {
  IO.Socket? _socket;
  String? mySocketId;
  String? currentPeerSocketId; // Track the peer we're in a call with

  // User list stream
  final StreamController<List<Map<String, dynamic>>> _usersController =
      StreamController<List<Map<String, dynamic>>>.broadcast();
  Stream<List<Map<String, dynamic>>> get usersStream => _usersController.stream;

  // Callbacks for call events
  Function(String, String, String)? onIncomingCall; // (callerSocketId, callerName, callType)
  Function(String, String)? onCallAccepted; // (receiverSocketId, receiverName)
  Function()? onCallRejected;
  Function()? onCallEnded;
  Function(String, Map<String, dynamic>)? onOffer; // (callerSocketId, offer)
  Function(String, Map<String, dynamic>)? onAnswer; // (receiverSocketId, answer)
  Function(String, Map<String, dynamic>)? onIceCandidate; // (senderSocketId, candidate)

  Future<void> connect(String serverAddress, String username) async {
    try {
      // Parse server address
      String url = serverAddress.startsWith('http')
          ? serverAddress
          : 'http://$serverAddress';

      // Initialize socket connection
      _socket = IO.io(
        url,
        IO.OptionBuilder()
            .setTransports(['websocket'])
            .disableAutoConnect()
            .build(),
      );

      // Setup a completer to wait for connection
      final completer = Completer<void>();

      // Setup listeners
      _setupListeners(username, completer);

      // Connect
      _socket!.connect();

      // Wait for connection
      await completer.future;
    } catch (e) {
      throw Exception('Failed to connect to server: $e');
    }
  }

  void _setupListeners(String username, Completer<void> completer) {
    // Connection established
    _socket!.on('connect', (_) {
      print('Connected to server');
      mySocketId = _socket!.id;
      // Register user
      _socket!.emit('register', username);
      // Complete the connection future
      if (!completer.isCompleted) {
        completer.complete();
      }
    });

    // User list updated
    _socket!.on('user-list', (data) {
      final List<Map<String, dynamic>> users = List<Map<String, dynamic>>.from(data);
      _usersController.add(users);
    });

    // Incoming call
    _socket!.on('incoming-call', (data) {
      // Track the caller as our peer when we receive a call
      currentPeerSocketId = data['callerSocketId'];
      if (onIncomingCall != null) {
        onIncomingCall!(
          data['callerSocketId'],
          data['callerName'],
          data['callType'],
        );
      }
    });

    // Call accepted
    _socket!.on('call-accepted', (data) {
      // Track the peer we're now in a call with
      currentPeerSocketId = data['receiverSocketId'];
      if (onCallAccepted != null) {
        onCallAccepted!(
          data['receiverSocketId'],
          data['receiverName'],
        );
      }
    });

    // Call rejected
    _socket!.on('call-rejected', (_) {
      // Clear current peer when call is rejected
      currentPeerSocketId = null;
      if (onCallRejected != null) {
        onCallRejected!();
      }
    });

    // Call ended
    _socket!.on('call-ended', (_) {
      // Clear current peer when call ends
      currentPeerSocketId = null;
      if (onCallEnded != null) {
        onCallEnded!();
      }
    });

    // WebRTC Signaling: Offer
    _socket!.on('offer', (data) {
      if (onOffer != null) {
        onOffer!(
          data['callerSocketId'],
          Map<String, dynamic>.from(data['offer']),
        );
      }
    });

    // WebRTC Signaling: Answer
    _socket!.on('answer', (data) {
      if (onAnswer != null) {
        onAnswer!(
          data['receiverSocketId'],
          Map<String, dynamic>.from(data['answer']),
        );
      }
    });

    // WebRTC Signaling: ICE Candidate
    _socket!.on('ice-candidate', (data) {
      if (onIceCandidate != null) {
        onIceCandidate!(
          data['senderSocketId'],
          Map<String, dynamic>.from(data['candidate']),
        );
      }
    });

    // Disconnection
    _socket!.on('disconnect', (_) {
      print('Disconnected from server');
    });
  }

  // Send call request
  void sendCallRequest(String targetSocketId, String callerName, String callType) {
    _socket!.emit('call-request', {
      'targetSocketId': targetSocketId,
      'callerName': callerName,
      'callType': callType,
    });
  }

  // Accept call
  void acceptCall(String callerSocketId, String receiverName) {
    _socket!.emit('call-accepted', {
      'callerSocketId': callerSocketId,
      'receiverName': receiverName,
    });
  }

  // Reject call
  void rejectCall(String callerSocketId) {
    _socket!.emit('call-rejected', {
      'callerSocketId': callerSocketId,
    });
  }

  // End call
  void endCall(String targetSocketId) {
    _socket!.emit('call-ended', {
      'targetSocketId': targetSocketId,
    });
  }

  // Send WebRTC offer to current peer
  void sendOfferToPeer(Map<String, dynamic> offer) {
    if (currentPeerSocketId != null) {
      print('📤 Sending offer to peer: $currentPeerSocketId');
      _socket!.emit('offer', {
        'targetSocketId': currentPeerSocketId,
        'offer': offer,
      });
    }
  }

  // Send WebRTC answer to current peer
  void sendAnswerToPeer(Map<String, dynamic> answer) {
    if (currentPeerSocketId != null) {
      print('📤 Sending answer to peer: $currentPeerSocketId');
      _socket!.emit('answer', {
        'targetSocketId': currentPeerSocketId,
        'answer': answer,
      });
    }
  }

  // Send WebRTC offer (legacy)
  void sendOffer(String targetSocketId, Map<String, dynamic> offer) {
    _socket!.emit('offer', {
      'targetSocketId': targetSocketId,
      'offer': offer,
    });
  }

  // Send WebRTC answer (legacy)
  void sendAnswer(String targetSocketId, Map<String, dynamic> answer) {
    _socket!.emit('answer', {
      'targetSocketId': targetSocketId,
      'answer': answer, // Fixed: was 'offer', should be 'answer'
    });
  }

  // Send ICE candidate to current peer
  void sendIceCandidateToPeer(Map<String, dynamic> candidate) {
    if (currentPeerSocketId != null) {
      print('📤 Sending ICE candidate to peer: $currentPeerSocketId');
      _socket!.emit('ice-candidate', {
        'targetSocketId': currentPeerSocketId,
        'candidate': candidate,
      });
    } else {
      print('❌ No current peer to send ICE candidate to');
    }
  }

  // Send ICE candidate (legacy method, kept for compatibility)
  void sendIceCandidate(String targetSocketId, Map<String, dynamic> candidate) {
    _socket!.emit('ice-candidate', {
      'targetSocketId': targetSocketId,
      'candidate': candidate,
    });
  }

  // Dispose
  void dispose() {
    _usersController.close();
    _socket?.disconnect();
    _socket?.dispose();
  }
}
