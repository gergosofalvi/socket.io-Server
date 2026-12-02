require('dotenv').config();
const path = require('path');
const express = require('express');
const http = require('http');
const { Server } = require('socket.io');
const { createAdapter } = require('@socket.io/redis-adapter');
const { createClient } = require('redis');

// Enabled by default; set EXCEPT_SOCKET_ID=false for original broadcast-to-all behavior
function isEnvFlagEnabled(name, defaultValue = true) {
    const raw = process.env[name];
    if (raw === undefined || String(raw).trim() === '') {
        return defaultValue;
    }
    return !['0', 'false', 'no', 'off'].includes(String(raw).trim().toLowerCase());
}

const exceptSocketIdEnabled = isEnvFlagEnabled('EXCEPT_SOCKET_ID', true);

const app = express();
const server = http.createServer(app);

const pubClient = createClient({
    url: process.env.REDIS_URL,
    password: process.env.REDIS_PASSWORD,
});
const subClient = pubClient.duplicate();

(async () => {
    await pubClient.connect();
    await subClient.connect();
    console.log('Redis connected.');

    const io = new Server(server, {
        cors: {
            origin: '*',
            methods: ['GET', 'POST'],
        },
        adapter: createAdapter(pubClient, subClient),
    });

    app.use(express.json());

    app.get('/health', (_req, res) => {
        res.status(200).json({ status: 'ok' });
    });

    app.get('/ready', async (_req, res) => {
        try {
            await pubClient.ping();
            return res.status(200).json({ status: 'ok' });
        } catch {
            return res.status(503).json({ status: 'error', error: 'redis' });
        }
    });

    app.use(express.static(path.join(__dirname, 'test')));

    // Broadcast to a channel; optionally exclude a socket by id
    function emitToChannel(channel, data, socketId) {
        const excludeId = exceptSocketIdEnabled
            ? (typeof socketId === 'string' ? socketId.trim() : socketId)
            : null;
        const target = excludeId
            ? io.to(channel).except(excludeId)
            : io.to(channel);
        target.emit('message', data);
    }

    // Middleware for authentication
    io.use((socket, next) => {
        const token = socket.handshake.auth?.token;
        if (token === process.env.AUTH_TOKEN) {
            return next();
        }
        return next(new Error('Authentication error'));
    });

    io.on('connection', (socket) => {
        console.log(`User connected: ${socket.id}`);

        // Join a channel
        socket.on('join-channel', (channel) => {
            socket.join(channel);
            console.log(`User joined channel: ${channel}`);
        });

        // Send event to a specific channel
        socket.on('send-event', ({ channel, data, socketId }) => {
            if (!channel || data === undefined) {
                return;
            }
            emitToChannel(channel, data, socketId);
        });

        // Handle disconnection
        socket.on('disconnect', () => {
            //console.log(`User disconnected: ${socket.id}`);
        });
    });

    // POST endpoint to send an event to a channel
    app.post('/send-event', (req, res) => {
        const authHeader = req.headers.authorization;

        if (!authHeader || !authHeader.startsWith('Bearer ')) {
            return res.status(401).json({ error: 'Unauthorized' });
        }

        const token = authHeader.split(' ')[1];
        if (token !== process.env.AUTH_TOKEN) {
            return res.status(401).json({ error: 'Invalid token' });
        }

        const { channel, data, socketId } = req.body;

        if (!channel || data === undefined) {
            return res.status(400).json({ error: 'Missing channel or data' });
        }

        emitToChannel(channel, data, socketId);
        return res.status(200).json({ success: true, message: 'Message sent' });
    });

    // Start server
    const PORT = process.env.PORT || 3155;
    server.listen(PORT, () => {
        console.log(`Server running on port ${PORT}`);
        console.log(`EXCEPT_SOCKET_ID: ${exceptSocketIdEnabled ? 'enabled' : 'disabled'}`);
    });
})();