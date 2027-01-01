const { Server } = require('socket.io');
const jwt = require('jsonwebtoken');
const env = require('../config/env');
const User = require('../models/User');

let ioInstance = null;
const onlineUserSockets = new Map();

function broadcastPresence(io) {
  const onlineUserIds = Array.from(onlineUserSockets.keys());
  io.emit('presence:update', { onlineUserIds });
}

function initSocketServer(httpServer) {
  const io = new Server(httpServer, {
    cors: {
      origin: env.corsOrigin === '*' ? '*' : env.corsOrigin.split(',').map((s) => s.trim()),
      methods: ['GET', 'POST', 'PUT', 'PATCH', 'DELETE'],
    },
    transports: ['websocket', 'polling'],
  });

  io.use(async (socket, next) => {
    try {
      const token =
        socket.handshake.auth?.token ||
        socket.handshake.headers?.authorization?.replace(/^Bearer\s+/i, '') ||
        socket.handshake.query?.token;
      if (!token) {
        return next(new Error('UNAUTHORIZED'));
      }
      const decoded = jwt.verify(String(token), env.jwtSecret);
      const user = await User.findById(decoded.sub).select('fullName role adda stand isActive approvalStatus');
      if (!user || !user.isActive || user.approvalStatus === 'pending' || user.approvalStatus === 'rejected') {
        return next(new Error('ACCOUNT_INACTIVE'));
      }
      socket.user = user;
      return next();
    } catch {
      return next(new Error('INVALID_TOKEN'));
    }
  });

  io.on('connection', (socket) => {
    const user = socket.user;
    const uid = String(user._id);
    const sockets = onlineUserSockets.get(uid) || new Set();
    sockets.add(socket.id);
    onlineUserSockets.set(uid, sockets);

    socket.join(`user:${uid}`);
    if (user.role === 'super_admin' || user.role === 'admin') {
      socket.join('role:super_admin');
    }
    if (user.adda) {
      socket.join(`adda:${user.adda}`);
    }
    if (user.stand) {
      socket.join(`stand:${user.stand}`);
    }

    broadcastPresence(io);

    socket.on('disconnect', () => {
      const set = onlineUserSockets.get(uid);
      if (set) {
        set.delete(socket.id);
        if (set.size === 0) {
          onlineUserSockets.delete(uid);
        }
      }
      broadcastPresence(io);
    });
  });

  ioInstance = io;
  return io;
}

function getIO() {
  return ioInstance;
}

function getOnlineUserIds() {
  return Array.from(onlineUserSockets.keys());
}

/**
 * Emit real-time event scoped strictly to authorized rooms (Super Admin + affected Adda/Stand or specific users).
 */
function emitRealtime({ event, payload = {}, addaId = null, standId = null, userIds = [] }) {
  if (!ioInstance || !event) return;

  const targets = new Set(['role:super_admin']);
  if (addaId) targets.add(`adda:${addaId}`);
  if (standId) targets.add(`stand:${standId}`);
  for (const uid of userIds) {
    if (uid) targets.add(`user:${uid}`);
  }

  let emitter = ioInstance;
  for (const room of targets) {
    emitter = emitter.to(room);
  }
  emitter.emit(event, {
    ...payload,
    timestamp: new Date().toISOString(),
  });
}

module.exports = {
  initSocketServer,
  getIO,
  getOnlineUserIds,
  emitRealtime,
};
