# Socket.IO High Availability Server with Redis

Public, ready-to-run real-time WebSocket server built with **Socket.IO** and the **Redis adapter**. Use it as a high-availability cluster (multiple nodes + Redis) or as a single-node Socket.IO backend for any project that needs channel-based messaging and an HTTP publish API.

## Download / install

| Source | URL |
|--------|-----|
| **GitHub repository** | https://github.com/gergosofalvi/socket.io-Server |
| **Docker image (GHCR)** | `ghcr.io/gergosofalvi/socket.io-server:latest` |
| **Helm repository** | https://gergosofalvi.github.io/socket.io-Server/ |

Clone from source:

```bash
git clone https://github.com/gergosofalvi/socket.io-Server.git
cd socket.io-Server
```

Or pull the public image:

```bash
docker pull ghcr.io/gergosofalvi/socket.io-server:latest
```

## Features

- **High availability or single node**: Scale horizontally with Redis, or run one instance
- **Token authentication**: Socket connections and HTTP requests require a valid token
- **Channel-based messaging**: Clients join channels and receive targeted broadcasts
- **Sender exclusion**: Optional `socketId` on `send-event` skips that client via Socket.IO `except`
- **HTTP API**: Publish events to channels without a WebSocket client
- **Browser test hub**: Open two clients from one page to verify HA and exclude behavior
- **Docker ready**: Public image on GitHub Container Registry
- **Helm chart**: Kubernetes install with Redis, HA replicas, Ingress, and generated secrets

## Docker image

Published automatically on every push to `main` / `master`:

```
ghcr.io/gergosofalvi/socket.io-server:latest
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

```bash
docker compose up -d
```

| Service | Port | Description |
|---------|------|-------------|
| `redis` | 6379 | Redis backend |
| `socketio-server01` | 3155 | Socket.IO instance #1 |
| `socketio-server02` | 3156 | Socket.IO instance #2 |

Both instances share messages through Redis.

### Development (build locally)

```bash
docker compose -f docker-compose.dev.yml up --build
```

## Kubernetes (Helm)

Chart: [`chart/`](chart/). Published Helm repo (GitHub Pages):

```
https://gergosofalvi.github.io/socket.io-Server/
```

```bash
helm repo add socket-io-server https://gergosofalvi.github.io/socket.io-Server/
helm repo update

helm install socketio socket-io-server/socket-io-server \
  --namespace socketio \
  --create-namespace
```

Local chart (this repository):

```bash
helm install socketio ./chart \
  --namespace socketio \
  --create-namespace
```

Get the generated token, then port-forward:

```bash
kubectl get secret -n socketio socketio-socket-io-server \
  -o jsonpath='{.data.AUTH_TOKEN}' | base64 -d; echo

kubectl port-forward -n socketio svc/socketio-socket-io-server 3155:3155
```

Ingress example (WebSocket timeouts included by default):

```yaml
ingress:
  enabled: true
  className: nginx
  hosts:
    - host: socketio.core.placcon.com
      paths:
        - path: /
          pathType: Prefix
```

Full values and external Redis: [`chart/README.md`](chart/README.md).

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
```

Run modes:

| Command | Use case |
|---------|----------|
| `npm run dev` | Local development — Node `--watch` restarts on file changes |
| `npm start` | One-shot process (foreground) |
| `npm run pm2:start` | Production-style process manager — restart on crash, timestamped file logs in `logs/` |
| `npm run pm2:logs` | Tail PM2 logs |
| `npm run pm2:stop` | Stop the PM2 app |

```bash
npm run dev
# or
npm start
# or
npm run pm2:start
npm run pm2:logs
```

Second instance for HA testing:

```bash
PORT=3156 npm start
# or with PM2:
PORT=3156 npx pm2 start ecosystem.config.cjs --name socket.io-server-3156
```

PM2 config: [`ecosystem.config.cjs`](ecosystem.config.cjs). The Docker image runs with **`pm2-runtime`** (container-friendly process manager). Prefer **Docker Compose** for multi-node HA; use `npm run pm2:start` on a bare host/VPS without containers.
## Environment variables

| Variable | Required | Description |
|----------|----------|-------------|
| `REDIS_URL` | yes | Redis connection URL, e.g. `redis://localhost:6379` |
| `REDIS_PASSWORD` | yes | Redis password |
| `AUTH_TOKEN` | yes | Token for Socket.IO auth and HTTP API |
| `PORT` | no | Server port (default: `3155`) |
| `NODE_ENV` | no | Environment name |
| `EXCEPT_SOCKET_ID` | no | When `true` (default if unset), honor optional `socketId` on `send-event` and skip that client. Set to `false` for original broadcast-to-all behavior |

## API

### WebSocket (Socket.IO)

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
| `send-event` | client → server | `{ channel, data, socketId? }` | Broadcast to channel; if `socketId` is non-empty, that socket is excluded |
| `message` | server → client | `data` | Incoming channel message |

Example with sender exclusion:

```js
socket.emit("send-event", {
  channel: "test-channel",
  data: { message: "Hello" },
  socketId: socket.id, // omit or leave empty to include everyone
});
```

### HTTP

```http
POST /send-event
Authorization: Bearer your-auth-token
Content-Type: application/json

{
  "channel": "test-channel",
  "data": { "message": "Hello from HTTP" },
  "socketId": "optional-socket-id-to-exclude"
}
```

If `socketId` is missing or empty, the event is delivered to every socket in the channel. If set and `EXCEPT_SOCKET_ID` is enabled (default), the server uses `io.to(channel).except(socketId).emit(...)`. Set `EXCEPT_SOCKET_ID=false` to ignore `socketId` and always broadcast to everyone (original factory behavior).

Health endpoints:

| Path | Purpose |
|------|---------|
| `GET /health` | Liveness — process is up |
| `GET /ready` | Readiness — Redis `PING` succeeds |

## Browser test hub

With the server running, open:

```
http://localhost:3155/
```

The hub (`test/index.html`) explains what you can test and opens **Client 01** (port `3155`) and **Client 02** (port `3156`) in new windows. From each client you can:

- Connect with a token and join a channel
- Send over WebSocket or `POST /send-event`
- Toggle **exclude my socketId** to verify sender exclusion
- Confirm HA: message sent on instance A appears on instance B

CLI clients remain available:

```bash
node test/client01.js
node test/client02.js
```

## CI/CD

GitHub Actions workflows:

| Workflow | Trigger | What it does |
|----------|---------|--------------|
| [`.github/workflows/docker-publish.yml`](.github/workflows/docker-publish.yml) | push to `main` / `master` or tag `v*` | Build and push `ghcr.io/gergosofalvi/socket.io-server` |
| [`.github/workflows/release-chart.yaml`](.github/workflows/release-chart.yaml) | changes under `chart/` or manual dispatch | Package the Helm chart and publish it to GitHub Pages |
| [`.github/workflows/helm-lint.yml`](.github/workflows/helm-lint.yml) | pull requests / chart changes | `helm lint` and template render |

On Docker publish:

1. Builds the Docker image
2. Pushes to `ghcr.io/gergosofalvi/socket.io-server`
3. Attempts to set package visibility to **public** (non-blocking)

Chart tags use `chart-v*` so they do not trigger the Docker workflow.

### First-time setup: GitHub Pages Helm repo

Artifact Hub and `helm repo add` both fetch `index.yaml` from the Pages URL. That file lives on the **`gh-pages`** branch. If Pages is set to `main`, `https://gergosofalvi.github.io/socket.io-Server/index.yaml` returns 404 and Artifact Hub reports *not a valid Helm repository*.

1. Add repository secret `HELM_GPG_PRIVATE_KEY` with the armored private key that matches `pgp-public-key.asc` (uid `hello@geri.app`). The chart still publishes unsigned if the secret is missing.
2. Push to `main` / `master` (or run **Release Chart**). The workflow publishes packages to `gh-pages`.
3. Repo **Settings → Pages → Build and deployment**: Source **Deploy from a branch**, branch **`gh-pages`**, folder **`/`** (not `main`).
4. Confirm `https://gergosofalvi.github.io/socket.io-Server/index.yaml` returns YAML, then add the repo in Artifact Hub.

### First-time setup: make the image public

1. Open [Package settings](https://github.com/users/gergosofalvi/packages/container/package/socket.io-server)
2. **Package settings** → **Change visibility** → **Public**

## Project structure

```
socket.io-Server/
├── server.js                 # Main server
├── ecosystem.config.cjs      # PM2 process + log config
├── Dockerfile                # Production image
├── docker-compose.yml        # Pull public image + Redis + 2 instances
├── docker-compose.dev.yml    # Local build + Redis + 2 instances
├── chart/                    # Helm chart (Socket.IO + Redis)
├── artifacthub-repo.yml      # Artifact Hub repo metadata
├── pgp-public-key.asc        # Chart signing public key
├── .github/workflows/        # CI/CD (Docker image + Helm Pages)
├── test/
│   ├── index.html            # Test hub (served at /)
│   ├── test01.html           # Browser client → :3155
│   ├── test02.html           # Browser client → :3156
│   ├── client01.js           # CLI client
│   └── client02.js           # CLI client
└── package.json
```

## License

MIT License
