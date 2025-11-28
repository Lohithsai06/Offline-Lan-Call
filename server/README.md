# LAN Call App - Server

🚀 **Node.js Signaling Server for Offline LAN-Based Audio/Video Calling**

This is the backend signaling server that enables WebRTC connections between Flutter mobile clients on the same LAN network.

---

## 📋 Features

- ✅ Socket.IO-based signaling server
- ✅ WebRTC offer/answer exchange
- ✅ ICE candidate relay
- ✅ User registration and management
- ✅ Call request/accept/reject handling
- ✅ Automatic local IP detection and display
- ✅ Zero-configuration CORS support for mobile clients

---

## 🛠️ Prerequisites

- **Node.js** (v14 or higher)
- **npm** or **yarn**

---

## 📦 Installation

1. Navigate to the server directory:
```powershell
cd "c:\Users\win10\Desktop\Webrtc project\server"
```

2. Install dependencies:
```powershell
npm install
```

---

## 🚀 Running the Server

### Start the server:
```powershell
npm start
```

### Or use nodemon for development (auto-restart on changes):
```powershell
npm run dev
```

### Expected Output:
```
========================================
🚀 LAN Calling Server Started!
========================================
🌐 Local server running at: http://192.168.0.106:8080
📱 Use this address in your Flutter app
========================================
```

**Note:** The IP address shown (e.g., `192.168.0.106:8080`) is your **local network IP**. Use this exact address in the Flutter app's landing page to connect.

---

## 📡 Server Endpoints

### HTTP Endpoint
- `GET /` - Returns server status message

### Socket.IO Events

#### Client → Server:
| Event | Data | Description |
|-------|------|-------------|
| `register` | `username` (string) | Register a new user |
| `call-request` | `{ targetSocketId, callerName, callType }` | Initiate a call |
| `call-accepted` | `{ callerSocketId, receiverName }` | Accept incoming call |
| `call-rejected` | `{ callerSocketId }` | Reject incoming call |
| `call-ended` | `{ targetSocketId }` | End active call |
| `offer` | `{ targetSocketId, offer }` | Send WebRTC offer |
| `answer` | `{ targetSocketId, answer }` | Send WebRTC answer |
| `ice-candidate` | `{ targetSocketId, candidate }` | Send ICE candidate |

#### Server → Client:
| Event | Data | Description |
|-------|------|-------------|
| `user-list` | `[{ socketId, username }]` | Updated list of connected users |
| `incoming-call` | `{ callerSocketId, callerName, callType }` | Notify incoming call |
| `call-accepted` | `{ receiverSocketId, receiverName }` | Notify call acceptance |
| `call-rejected` | - | Notify call rejection |
| `call-ended` | - | Notify call termination |
| `offer` | `{ callerSocketId, offer }` | Relay WebRTC offer |
| `answer` | `{ receiverSocketId, answer }` | Relay WebRTC answer |
| `ice-candidate` | `{ senderSocketId, candidate }` | Relay ICE candidate |

---

## 🌐 Network Setup

### 1. **Wi-Fi Network:**
- Ensure your computer (server) is connected to a Wi-Fi network
- Connect all mobile devices to the **same Wi-Fi network**
- Use the displayed IP address in the Flutter app

### 2. **Mobile Hotspot:**
- Create a mobile hotspot from one device
- Connect the computer (server) to this hotspot
- Connect other mobile devices to the same hotspot
- Use the displayed IP address in the Flutter app

---

## 🔍 Troubleshooting

### Server doesn't show IP address:
- Make sure you're connected to a network (Wi-Fi or Ethernet)
- Restart the server after connecting to the network

### Clients can't connect:
- Verify all devices are on the same network
- Check firewall settings (allow port 8080)
- Try disabling VPN if active
- Use the exact IP:port shown in the terminal

### Server crashes:
- Check if port 8080 is already in use
- Run: `netstat -ano | findstr :8080` to check
- Kill the process or change the port in `server.js`

---

## 📂 Project Structure

```
server/
├── server.js              # Main server file
├── socket/
│   └── signaling.js       # Socket.IO event handlers
├── package.json           # Dependencies
└── README.md             # This file
```

---

## 🔧 Configuration

To change the server port, edit `server.js`:

```javascript
const PORT = 8080; // Change to your preferred port
```

---

## 📝 Logs

The server logs all important events:
- ✅ User connections/disconnections
- 📞 Call requests and status
- 📤 Signaling messages (offer/answer/ICE)
- 📋 User list broadcasts

---

## 🛡️ Security Note

⚠️ **This server is designed for LOCAL NETWORKS ONLY**. It has CORS disabled for easy mobile access. **Do NOT expose this server to the public internet** without proper security measures.

---

## 📄 License

MIT License - Feel free to use and modify for your projects.

---

## 🤝 Support

For issues or questions:
1. Check the troubleshooting section
2. Verify network connectivity
3. Check server logs for error messages

---

**Happy Calling! 📞**
