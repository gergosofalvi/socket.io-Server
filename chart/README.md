# socket-io-server

![Version: 1.0.0](https://img.shields.io/badge/Version-1.0.0-informational?style=flat-square) ![Type: application](https://img.shields.io/badge/Type-application-informational?style=flat-square) ![AppVersion: 3.2.1](https://img.shields.io/badge/AppVersion-3.2.1-informational?style=flat-square)

Helm chart for the [Socket.IO high-availability server](https://github.com/gergosofalvi/socket.io-Server). It runs two Socket.IO replicas by default, deploys Redis for the adapter, generates `AUTH_TOKEN` and `REDIS_PASSWORD` on first install, and exposes HTTP plus WebSocket on port `3155`.

Helm repository: `https://gergosofalvi.github.io/socket.io-Server/`

Image: `ghcr.io/gergosofalvi/socket.io-server:3.2.1`.

## Prerequisites

- Kubernetes 1.25 or newer
- Helm 3
- Ingress controller, when `ingress.enabled` is true (nginx annotations are set by default for long-lived WebSocket connections)

## Install

From GitHub Pages (published Helm repo):

```bash
helm repo add socket-io-server https://gergosofalvi.github.io/socket.io-Server/
helm repo update

helm install socketio socket-io-server/socket-io-server \
  --namespace socketio \
  --create-namespace
```

From this repository (local chart):

```bash
helm install socketio ./chart \
  --namespace socketio \
  --create-namespace
```

Wait for the pods:

```bash
kubectl get pods -n socketio -w
```

Read the generated auth token:

```bash
kubectl get secret -n socketio socketio-socket-io-server \
  -o jsonpath='{.data.AUTH_TOKEN}' | base64 -d
echo
```

Port-forward and publish an event:

```bash
kubectl port-forward -n socketio svc/socketio-socket-io-server 3155:3155

export TOKEN=$(kubectl get secret -n socketio socketio-socket-io-server \
  -o jsonpath='{.data.AUTH_TOKEN}' | base64 -d)

curl -X POST http://127.0.0.1:3155/send-event \
  -H "Authorization: Bearer $TOKEN" \
  -H "Content-Type: application/json" \
  -d '{"channel":"test-channel","data":{"message":"Hello from Helm"}}'
```

Clients connect with Socket.IO:

```js
const socket = io("http://127.0.0.1:3155", {
  auth: { token: process.env.TOKEN },
});
socket.emit("join-channel", "test-channel");
```

## Example with Ingress

Save as `values-socketio.yaml`:

```yaml
image:
  repository: ghcr.io/gergosofalvi/socket.io-server
  tag: "3.2.1"

replicaCount: 2

auth:
  token: "change-me"

ingress:
  enabled: true
  className: nginx
  hosts:
    - host: socketio.core.placcon.com
      paths:
        - path: /
          pathType: Prefix
  tls:
    - secretName: socketio-tls
      hosts:
        - socketio.core.placcon.com
```

```bash
helm install socketio socket-io-server/socket-io-server \
  --namespace socketio \
  --create-namespace \
  -f values-socketio.yaml
```

Upgrade with the same file:

```bash
helm upgrade socketio socket-io-server/socket-io-server \
  --namespace socketio \
  -f values-socketio.yaml
```

## External Redis

```yaml
redis:
  enabled: false

externalRedis:
  url: redis://redis.default.svc.cluster.local:6379
  password: "your-redis-password"
```

## Configuration

| Key | Default | Description |
| --- | --- | --- |
| `replicaCount` | `2` | Socket.IO pods (Redis adapter shares rooms/events) |
| `image.repository` | `ghcr.io/gergosofalvi/socket.io-server` | Server image |
| `image.tag` | `3.2.1` | Image tag |
| `auth.token` | `""` | API/Socket token; generated on first install if empty |
| `existingSecret` | `""` | Use this secret for `AUTH_TOKEN` and `REDIS_PASSWORD` |
| `server.port` | `3155` | Container port |
| `server.exceptSocketId` | `true` | Honor optional `socketId` on `send-event` |
| `redis.enabled` | `true` | Deploy in-cluster Redis |
| `redis.persistence.size` | `1Gi` | Redis volume size |
| `externalRedis.url` | `""` | Redis URL when `redis.enabled` is false |
| `service.type` | `ClusterIP` | Service type |
| `service.sessionAffinity` | `ClientIP` | Sticky sessions for Engine.IO polling |
| `ingress.enabled` | `false` | Create an Ingress |
| `autoscaling.enabled` | `false` | Horizontal pod autoscaler |
| `podAntiAffinity` | `soft` | Spread Socket.IO pods (`soft`, `hard`, `none`) |
| `resources.requests.cpu` | `100m` | CPU request |
| `resources.requests.memory` | `128Mi` | Memory request |

Empty `auth.token` / `redis.auth.password` are generated once and reused on `helm upgrade` via a lookup of the existing Secret. Set them explicitly (or `existingSecret`) for GitOps.

## Source

* <https://github.com/gergosofalvi/socket.io-Server>
