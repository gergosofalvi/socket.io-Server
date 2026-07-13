# Socket.IO High Availability Server with Redis

Real-time WebSocket server built with **Socket.IO** and **Redis adapter**, designed for horizontal scaling across multiple instances. Includes token-based authentication, channel-based messaging, and an HTTP endpoint for server-side event publishing.

## Features

- **High availability**: Multiple server instances share state through Redis
- **Token authentication**: Socket connections and HTTP requests require a valid token
- **Channel-based messaging**: Clients join channels and receive targeted broadcasts
- **HTTP API**: Send events to channels without a WebSocket client
- **Docker ready**: Public image on GitHub Container Registry

## Docker image

Published automatically on every push to `main` / `master`:

```
ghcr.io/gergosofalvi/socket.io-server:latest
```

Pull manually:

```bash
docker pull ghcr.io/gergosofalvi/socket.io-server:latest
```

Run a single instance:

```bash
docker run --rm -p 3155:3155 \
  -e REDIS_URL=redis://host.docker.internal:6379 \
  -e REDIS_PASSWORD=your-redis-password \
  -e AUTH_TOKEN=your-auth-token \
  ghcr.io/gergosofalvi/socket.io-server:latest
```

## Quick start with Docker Compose

### Production (pull public image)

Uses the pre-built image from GitHub Container Registry:

```bash
docker compose up -d
```

This starts:

| Service | Port | Description |
|---------|------|-------------|
| `redis` | 6379 | Redis backend |
| `socketio-server01` | 3155 | Socket.IO instance #1 |
| `socketio-server02` | 3156 | Socket.IO instance #2 |

Both server instances use the same public image and share messages through Redis.

### Development (build locally)

Builds the image from the current repository:

```bash
docker compose -f docker-compose.dev.yml up --build
```

Use this when changing server code and testing the Docker setup locally.

## Local development without Docker

### Prerequisites

- Node.js **24.18.0+** (see `.nvmrc`)
- Redis server

### Setup

```bash
nvm use
npm install
cp .env-dist .env
# edit .env with your values
node server.js
```

Run a second instance for HA testing:

```bash
PORT=3156 node server.js
```

## Environment variables

| Variable | Required | Description |
|----------|----------|-------------|
| `REDIS_URL` | yes | Redis connection URL, e.g. `redis://localhost:6379` |
| `REDIS_PASSWORD` | yes | Redis password |
| `AUTH_TOKEN` | yes | Token for Socket.IO auth and HTTP API |
| `PORT` | no | Server port (default: `3155`) |
| `NODE_ENV` | no | Environment name |

## API

### WebSocket (Socket.IO)

Connect with token authentication:

```js
const io = require("socket.io-client");

const socket = io("http://127.0.0.1:3155", {
  auth: { token: "your-auth-token" },
});
```

Events:

| Event | Direction | Payload | Description |
|-------|-----------|---------|-------------|
| `join-channel` | client → server | `"channel-name"` | Join a channel |
| `send-event` | client → server | `{ channel, data }` | Broadcast to channel |
| `message` | server → client | `data` | Incoming channel message |

Test clients are in the `test/` folder:

```bash
node test/client01.js
node test/client02.js
```

### HTTP

```http
POST /send-event
Authorization: Bearer your-auth-token
Content-Type: application/json

{
  "channel": "test-channel",
  "data": { "message": "Hello from HTTP" }
}
```

## CI/CD

GitHub Actions workflow: [`.github/workflows/docker-publish.yml`](.github/workflows/docker-publish.yml)

On push to `main` / `master` or on version tags (`v*`):

1. Builds the Docker image
2. Pushes to `ghcr.io/gergosofalvi/socket.io-server`
3. Attempts to set package visibility to **public** (non-blocking)

Manual trigger is also available from the **Actions** tab.

### First-time setup: make the image public

GHCR packages are **private by default**. GitHub often does not allow changing visibility through the API for user-owned packages, so after the first successful workflow run you may need a one-time manual step:

1. Open [Package settings](https://github.com/users/gergosofalvi/packages/container/package/socket.io-server)
2. **Package settings** → **Change visibility** → **Public**

After that, `docker pull ghcr.io/gergosofalvi/socket.io-server:latest` works without authentication.

## Project structure

```
socket.io-Server/
├── server.js                 # Main server
├── Dockerfile                # Production image
├── docker-compose.yml        # Pull public image + Redis + 2 instances
├── docker-compose.dev.yml    # Local build + Redis + 2 instances
├── .github/workflows/        # CI/CD
├── test/                     # Sample clients
└── package.json
```

## License

MIT License
