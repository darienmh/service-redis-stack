# Service Redis Stack

Docker template to run **Redis Stack** (Redis + modules: Search, JSON,
TimeSeries, Bloom and, optionally, Gears/RedisInsight), fully configurable via
environment variables, with **safe defaults**.

Works for both a simple `docker compose` setup and a **Docker Swarm** deployment.

## 🚀 Features

- Selectable base image: `redis-stack-server` (lightweight, no UI) or `redis-stack` (with RedisInsight).
- **Opt-in modules**: load only the ones you use → less RAM.
- Configurable memory, eviction policy and persistence.
- **Safe binding by default** (`127.0.0.1`) + internal network for container-to-container access.
- Controllable `protected-mode` and `requirepass`; no password = explicit warning.
- Healthcheck that **does not leak the password** in `docker inspect`.
- Multiarch build (amd64/arm64) and Swarm deployment with included scripts.

## 📋 Requirements

- Docker and Docker Compose (v2).
- For Swarm: `docker swarm init` and a registry to push the custom image to.

## 🔧 Configuration

```bash
cp example.env .env
```

Adjust `.env`. Generate a strong password:

```bash
openssl rand -base64 30 | tr -dc 'a-zA-Z0-9' | head -c 30 && echo
```

### Variables

| Variable | Default | Description |
|---|---|---|
| `REDIS_VERSION` | `latest` | Image tag. **Pin a version in prod.** |
| `REDIS_IMAGE` | `redis/redis-stack-server` | Base variant. `redis/redis-stack` adds RedisInsight. |
| `CONTAINER_NAME` | `redis_stack` | Container / stack name. |
| `BIND_HOST` | `127.0.0.1` | Host interface to publish on. `0.0.0.0` = exposed to the network. |
| `REDIS_EXTERNAL_PORT` | `6379` | Redis external port. |
| `PROTECTED_MODE` | `yes` | Redis `protected-mode`. |
| `REDIS_PASSWORD` | — | `requirepass`. Empty = no auth (dev only). |
| `MAXMEMORY` | `1gb` | RAM limit. **Tune it to your machine.** |
| `MAXMEMORY_POLICY` | `allkeys-lru` | Eviction policy. |
| `APPENDONLY` | `yes` | AOF persistence. |
| `APPENDFSYNC` | `everysec` | `everysec` / `always` / `no`. |
| `MODULE_SEARCH` | `yes` | Load RediSearch. |
| `MODULE_JSON` | `yes` | Load RedisJSON. |
| `MODULE_TIMESERIES` | `yes` | Load RedisTimeSeries. |
| `MODULE_BLOOM` | `yes` | Load RedisBloom. |
| `MODULE_GEARS` | `no` | Load RedisGears (V8, heavy on RAM). |
| `REDISINSIGHT_ENABLED` | `no` | Start the UI (requires `REDIS_IMAGE=redis/redis-stack`). |
| `REDISINSIGHT_EXTERNAL_PORT` | `8001` | RedisInsight port. |
| `REDIS_REPLICAS` | `1` | Replicas in Swarm. |
| `IMAGE_NAME` | `custom_redis_stack` | Custom image name (Swarm). |

> Any directive not exposed as a variable can be added in `redis-stack.conf`
> (the entrypoint flags override it).

## 🚀 Usage — Docker Compose

```bash
docker compose up -d      # start
docker compose logs -f    # view logs
docker compose down       # stop
```

## 🐳 Usage — Docker Swarm

```bash
# 1) Build and push the multiarch image (IMAGE_NAME must point to your registry)
sh build-image.sh

# 2) Deploy the stack
sh deploy-service.sh
```

## 🔍 Access

- Redis: `redis://localhost:6379` (with `BIND_HOST=127.0.0.1`).
- From another container on the same network: host `redis`, port `6379` (no published port needed).
- RedisInsight (if enabled): `http://localhost:8001`.

```bash
redis-cli -a "$REDIS_PASSWORD" ping
```

## 🔒 Security

- **Do not publish `6379` on `0.0.0.0`** unless you really need to. By default it
  is published only on `127.0.0.1`. If Redis is only consumed by other containers,
  don't publish a port and use the `redis-net` network instead.
- Always set `REDIS_PASSWORD` and keep `PROTECTED_MODE=yes`.
- `.env` and `redis-data/` are in `.gitignore`: never commit secrets or data.
- In **Swarm** the port is published via the routing mesh (all node IPs). For
  internal service-to-service use, connect over the overlay network and don't
  publish a port.

## 📁 Structure

```
.
├── Dockerfile               # custom image (Swarm), variant selectable via ARG
├── docker-compose.yml       # simple deployment
├── docker-compose-stack.yml # Swarm deployment
├── entrypoint.sh            # startup parameterized via env
├── redis-stack.conf         # optional advanced overrides
├── build-image.sh           # multiarch build + push
├── deploy-service.sh        # Swarm stack deployment
├── example.env              # configuration template
└── redis-data/              # persistent data (git-ignored)
```

## 🔄 Healthcheck

Every 30s, 20s timeout, 3 retries. The password is evaluated inside the
container at runtime, so it **does not appear** in `docker inspect`.

## 📝 License

MIT

## 🤝 Contributing

Please open an issue first to discuss the changes you'd like to make.
