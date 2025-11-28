const express = require('express');
const http = require('http');
const socketIO = require('socket.io');
const os = require('os');

const app = express();
const server = http.createServer(app);
const io = socketIO(server, {
  cors: {
    origin: "*",
    methods: ["GET", "POST"]
  }
});

const PORT = 3000;

// Store connected users
const users = new Map(); // socketId -> { socketId, username }

// Get local IP address
function getLocalIPAddress() {
  const interfaces = os.networkInterfaces();
  for (const name of Object.keys(interfaces)) {
    for (const iface of interfaces[name]) {
      // Skip internal and non-IPv4 addresses
      if (iface.family === 'IPv4' && !iface.internal) {
        return iface.address;
      }
    }
  }
  return 'localhost';
}

app.get('/', (req, res) => {
  res.send('WebRTC Signaling Server is Running');
});

// Import signaling handlers
require('./socket/signaling')(io, users);

server.listen(PORT, '0.0.0.0', () => {
  const localIP = getLocalIPAddress();
  console.log('\n========================================');
  console.log('🚀 LAN Calling Server Started!');
  console.log('========================================');
  console.log(`🌐 Local server running at: http://${localIP}:${PORT}`);
  console.log(`📱 Use this address in your Flutter app`);
  console.log('========================================\n');
});
