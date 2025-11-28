module.exports = (io, users) => {
  // Track active call sessions: callId -> { callerId, receiverId }
  const activeCalls = new Map();
  
  io.on('connection', (socket) => {
    console.log(`✅ New connection: ${socket.id}`);

    // User registration
    socket.on('register', (username) => {
      users.set(socket.id, {
        socketId: socket.id,
        username: username
      });
      
      console.log(`👤 User registered: ${username} (${socket.id})`);
      
      // Broadcast updated user list to all clients
      broadcastUserList();
    });

    // Call request
    socket.on('call-request', (data) => {
      const { targetSocketId, callerName, callType } = data;
      console.log(`📞 Call request from ${callerName} to ${targetSocketId} (${callType})`);
      
      io.to(targetSocketId).emit('incoming-call', {
        callerSocketId: socket.id,
        callerName: callerName,
        callType: callType
      });
    });

    // Call accepted
    socket.on('call-accepted', (data) => {
      const { callerSocketId, receiverName } = data;
      console.log(`✅ Call accepted by ${receiverName}`);
      
      // Create call session
      const callId = `${callerSocketId}-${socket.id}`;
      activeCalls.set(callId, {
        callerId: callerSocketId,
        receiverId: socket.id
      });
      console.log(`📞 Active call session created: ${callId}`);
      
      io.to(callerSocketId).emit('call-accepted', {
        receiverSocketId: socket.id,
        receiverName: receiverName
      });
    });

    // Call rejected
    socket.on('call-rejected', (data) => {
      const { callerSocketId } = data;
      console.log(`❌ Call rejected by ${socket.id}`);
      
      // Remove any potential call session
      const callToRemove = findAndRemoveCallSession(socket.id);
      if (callToRemove) {
        console.log(`🗑️ Removed rejected call session: ${callToRemove.callId}`);
      }
      
      io.to(callerSocketId).emit('call-rejected');
    });

    // Call ended
    socket.on('call-ended', (data) => {
      const { targetSocketId } = data;
      console.log(`📴 Call ended by ${socket.id}`);
      
      // Remove call session
      const callToRemove = findAndRemoveCallSession(socket.id);
      if (callToRemove) {
        console.log(`🗑️ Removed call session: ${callToRemove.callId}`);
      }
      
      if (targetSocketId) {
        io.to(targetSocketId).emit('call-ended');
      }
    });

    // WebRTC Signaling: Offer
    socket.on('offer', (data) => {
      const { targetSocketId, offer } = data;
      
      // Verify this is a valid call participant
      const callSession = findCallSession(socket.id, targetSocketId);
      if (callSession) {
        console.log(`📤 Forwarding offer: ${socket.id} -> ${targetSocketId} (Call: ${callSession.callId})`);
        io.to(targetSocketId).emit('offer', {
          callerSocketId: socket.id,
          offer: offer
        });
      } else {
        console.log(`❌ Rejected offer: No active call session between ${socket.id} and ${targetSocketId}`);
      }
    });

    // WebRTC Signaling: Answer
    socket.on('answer', (data) => {
      const { targetSocketId, answer } = data;
      
      // Verify this is a valid call participant
      const callSession = findCallSession(socket.id, targetSocketId);
      if (callSession) {
        console.log(`📥 Forwarding answer: ${socket.id} -> ${targetSocketId} (Call: ${callSession.callId})`);
        io.to(targetSocketId).emit('answer', {
          receiverSocketId: socket.id,
          answer: answer
        });
      } else {
        console.log(`❌ Rejected answer: No active call session between ${socket.id} and ${targetSocketId}`);
      }
    });

    // WebRTC Signaling: ICE Candidate
    socket.on('ice-candidate', (data) => {
      const { targetSocketId, candidate } = data;
      
      // Verify this is a valid call participant and NOT self
      if (socket.id === targetSocketId) {
        console.log(`❌ Blocked self-forwarding ICE candidate from ${socket.id}`);
        return;
      }
      
      const callSession = findCallSession(socket.id, targetSocketId);
      if (callSession) {
        console.log(`🧊 Forwarding ICE candidate: ${socket.id} -> ${targetSocketId} (Call: ${callSession.callId})`);
        io.to(targetSocketId).emit('ice-candidate', {
          senderSocketId: socket.id,
          candidate: candidate
        });
      } else {
        console.log(`❌ Rejected ICE candidate: No active call session between ${socket.id} and ${targetSocketId}`);
      }
    });

    // User disconnection
    socket.on('disconnect', () => {
      const user = users.get(socket.id);
      if (user) {
        console.log(`👋 User disconnected: ${user.username} (${socket.id})`);
        
        // End any active calls for this user
        const callToRemove = findAndRemoveCallSession(socket.id);
        if (callToRemove) {
          const otherPeer = callToRemove.callerId === socket.id ? callToRemove.receiverId : callToRemove.callerId;
          io.to(otherPeer).emit('call-ended');
          console.log(`📴 Ended call due to disconnection: ${callToRemove.callId}`);
        }
        
        users.delete(socket.id);
        broadcastUserList();
      } else {
        console.log(`❌ Unknown user disconnected: ${socket.id}`);
      }
    });

    // Helper function to find call session between two users
    function findCallSession(socketId1, socketId2) {
      for (const [callId, callData] of activeCalls) {
        if ((callData.callerId === socketId1 && callData.receiverId === socketId2) ||
            (callData.callerId === socketId2 && callData.receiverId === socketId1)) {
          return { callId, ...callData };
        }
      }
      return null;
    }

    // Helper function to find and remove call session for a user
    function findAndRemoveCallSession(socketId) {
      for (const [callId, callData] of activeCalls) {
        if (callData.callerId === socketId || callData.receiverId === socketId) {
          activeCalls.delete(callId);
          return { callId, ...callData };
        }
      }
      return null;
    }

    // Helper function to broadcast user list
    function broadcastUserList() {
      const userList = Array.from(users.values()).map(user => ({
        socketId: user.socketId,
        username: user.username
      }));
      
      io.emit('user-list', userList);
      console.log(`📋 Broadcasting user list (${userList.length} users)`);
    }
  });
};
