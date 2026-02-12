const express = require('express');
const { WebSocketServer, WebSocket } = require('ws');
const http = require('http');
const cors = require('cors');
const { v4: uuidv4 } = require('uuid');
require('dotenv').config();

const app = express();
app.use(cors());
app.use(express.json());

const server = http.createServer(app);
const wss = new WebSocketServer({ server });

// تخزين الاتصالات النشطة
const clients = new Map(); // userId -> { ws, userId, lastSeen }
const callSessions = new Map(); // callId -> { caller, callee, channel }

// ============ HTTP Endpoints لـ Agora Token ============
app.get('/api/health', (req, res) => {
  res.json({ status: 'ok', timestamp: new Date().toISOString() });
});

// إنشاء Token لـ Agora (مؤقت للتطوير)
app.post('/api/agora/token', (req, res) => {
  const { channelName, uid } = req.body;
  
  // في الإنتاج، استخدم library رسمية مثل agora-access-token
  // هذا مثال مبسط للتطوير فقط
  const mockToken = `006_${channelName}_mock_token_${uuidv4()}`;
  
  res.json({
    token: mockToken,
    channelName,
    uid: uid || 0,
    expiresAt: Date.now() + 24 * 3600 * 1000, // 24 ساعة
  });
});

// ============ WebSocket Signaling Server ============
wss.on('connection', (ws, req) => {
  // استخراج userId من query string
  const urlParams = new URL(req.url, `http://${req.headers.host}`).searchParams;
  const userId = urlParams.get('userId');
  
  if (!userId) {
    ws.close(4000, 'User ID required');
    return;
  }

  console.log(`🔵 User connected: ${userId}`);
  
  // تخزين اتصال المستخدم
  clients.set(userId, {
    ws,
    userId,
    connectedAt: new Date(),
    lastSeen: new Date(),
  });

  // إرسال تأكيد الاتصال
  ws.send(JSON.stringify({
    event: 'connection',
    data: 'connected',
    userId,
    timestamp: new Date().toISOString(),
  }));

  // إرسال قائمة المستخدمين المتصلين (للتطوير)
  const onlineUsers = Array.from(clients.keys());
  ws.send(JSON.stringify({
    event: 'users_online',
    data: onlineUsers,
  }));

  // معالجة الرسائل الواردة
  ws.on('message', (data) => {
    try {
      const message = JSON.parse(data.toString());
      handleSignalingMessage(ws, userId, message);
    } catch (error) {
      console.error('Error parsing message:', error);
    }
  });

  // معالجة قطع الاتصال
  ws.on('close', () => {
    console.log(`🔴 User disconnected: ${userId}`);
    clients.delete(userId);
    
    // إعلام الآخرين بانقطاع المستخدم
    broadcastToAll({
      event: 'user_offline',
      userId,
      timestamp: new Date().toISOString(),
    }, userId);
  });

  // تحديث آخر ظهور كل 30 ثانية
  const interval = setInterval(() => {
    if (clients.has(userId)) {
      clients.get(userId).lastSeen = new Date();
    }
  }, 30000);

  ws.on('error', (error) => {
    console.error(`WebSocket error for user ${userId}:`, error);
  });
});

// معالجة إشارات WebSocket
function handleSignalingMessage(ws, userId, message) {
  console.log(`📨 Message from ${userId}:`, message.type);

  switch (message.type) {
    case 'incoming_call':
      handleIncomingCall(userId, message);
      break;
    case 'call_accepted':
      handleCallAccepted(userId, message);
      break;
    case 'call_rejected':
      handleCallRejected(userId, message);
      break;
    case 'call_ended':
      handleCallEnded(userId, message);
      break;
    case 'ice_candidate':
      handleIceCandidate(userId, message);
      break;
    case 'typing':
      handleTyping(userId, message);
      break;
    default:
      console.warn('Unknown message type:', message.type);
  }
}

// إرسال إشارة المكالمة الواردة
function handleIncomingCall(callerId, message) {
  const { to: calleeId, channel, callerName, callerAvatar } = message;
  const callee = clients.get(calleeId);
  
  if (callee && callee.ws.readyState === WebSocket.OPEN) {
    const callId = uuidv4();
    
    // تخزين جلسة المكالمة
    callSessions.set(callId, {
      callId,
      caller: callerId,
      callee: calleeId,
      channel,
      status: 'ringing',
      startedAt: new Date(),
    });

    callee.ws.send(JSON.stringify({
      event: 'incoming_call',
      type: 'incoming_call',
      from: callerId,
      callerName,
      callerAvatar,
      channel,
      callId,
      timestamp: new Date().toISOString(),
    }));
    
    console.log(`📞 Call from ${callerId} to ${calleeId}`);
  }
}

// معالجة قبول المكالمة
function handleCallAccepted(calleeId, message) {
  const { to: callerId, channel } = message;
  const caller = clients.get(callerId);
  
  if (caller && caller.ws.readyState === WebSocket.OPEN) {
    caller.ws.send(JSON.stringify({
      event: 'call_accepted',
      type: 'call_accepted',
      from: calleeId,
      channel,
      timestamp: new Date().toISOString(),
    }));
    
    // تحديث حالة المكالمة
    callSessions.forEach((session, id) => {
      if (session.caller === callerId && session.callee === calleeId) {
        session.status = 'active';
      }
    });
  }
}

// معالجة رفض المكالمة
function handleCallRejected(calleeId, message) {
  const { to: callerId } = message;
  const caller = clients.get(callerId);
  
  if (caller && caller.ws.readyState === WebSocket.OPEN) {
    caller.ws.send(JSON.stringify({
      event: 'call_rejected',
      type: 'call_rejected',
      from: calleeId,
      timestamp: new Date().toISOString(),
    }));
  }
}

// معالجة إنهاء المكالمة
function handleCallEnded(userId, message) {
  const { to: otherUserId, channel } = message;
  const otherUser = clients.get(otherUserId);
  
  if (otherUser && otherUser.ws.readyState === WebSocket.OPEN) {
    otherUser.ws.send(JSON.stringify({
      event: 'call_ended',
      type: 'call_ended',
      from: userId,
      channel,
      timestamp: new Date().toISOString(),
    }));
  }
}

// معالجة ICE Candidates (لـ WebRTC - احتياطي)
function handleIceCandidate(userId, message) {
  const { to: targetId, candidate } = message;
  const target = clients.get(targetId);
  
  if (target && target.ws.readyState === WebSocket.OPEN) {
    target.ws.send(JSON.stringify({
      event: 'ice_candidate',
      from: userId,
      candidate,
      timestamp: new Date().toISOString(),
    }));
  }
}

// معالجة حالة الكتابة
function handleTyping(userId, message) {
  const { to: targetId, isTyping } = message;
  const target = clients.get(targetId);
  
  if (target && target.ws.readyState === WebSocket.OPEN) {
    target.ws.send(JSON.stringify({
      event: 'typing',
      from: userId,
      isTyping,
      timestamp: new Date().toISOString(),
    }));
  }
}

// بث رسالة لجميع المستخدمين
function broadcastToAll(message, excludeUserId = null) {
  clients.forEach((client, userId) => {
    if (userId !== excludeUserId && client.ws.readyState === WebSocket.OPEN) {
      client.ws.send(JSON.stringify(message));
    }
  });
}

const PORT = process.env.PORT || 8080;
server.listen(PORT, () => {
  console.log(`🚀 Signaling server running on port ${PORT}`);
  console.log(`📡 WebSocket endpoint: ws://localhost:${PORT}`);
  console.log(`🔗 HTTP endpoint: http://localhost:${PORT}`);
});