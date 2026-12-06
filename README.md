# Revive - Minimalist Docker Container Watcher

Revive periodically checks your Docker host for **stopped containers** and starts them again. It is a lightweight safety net for services that should always be running.

---

## Features

- Restarts containers with status `exited` at a configurable interval
- Opt-out per container via label `revive.enable=false`
- Optionally ignores containers without a restart policy (test and one-off containers)
- Always ignores run-once containers started with `--rm`
- Healthcheck that verifies access to the Docker API
- Stops immediately on `docker stop`
- Minimal Alpine-based image, multi-arch: `amd64`, `arm64`, `arm/v7`

---

## Usage

### Docker Compose / Portainer Stack

```yaml
services:
  revive:
    image: boingbasti/revive:latest
    container_name: docker-revive
    restart: always
    environment:
      - REVIVE_INTERVAL=60
      - REVIVE_SKIP_NO_RESTART_POLICY=true
    volumes:
      - /var/run/docker.sock:/var/run/docker.sock
      - /etc/localtime:/etc/localtime:ro
```

### Docker CLI

```bash
docker run -d \
  --name docker-revive \
  --restart always \
  -v /var/run/docker.sock:/var/run/docker.sock \
  -v /etc/localtime:/etc/localtime:ro \
  -e REVIVE_INTERVAL=60 \
  -e REVIVE_SKIP_NO_RESTART_POLICY=true \
  boingbasti/revive:latest
```

The `/etc/localtime` mount is optional and only makes log timestamps use the host's time zone.

---

## Configuration

| Variable | Default | Description |
|---|---|---|
| `REVIVE_INTERVAL` | `60` | Check interval in seconds. Must be an integer ≥ 1; invalid values fall back to 60. |
| `REVIVE_SKIP_NO_RESTART_POLICY` | `false` | If `true`, containers with restart policy `no` are left alone. Recommended. |

---

## Which containers are restarted?

On every check, Revive looks at all containers with status `exited` and starts each one **unless**:

| Condition | Why |
|---|---|
| Started with `--rm` (AutoRemove) | Run-once container, meant to disappear after it finishes |
| Label `revive.enable=false` | Explicitly excluded |
| Restart policy `no` and `REVIVE_SKIP_NO_RESTART_POLICY=true` | Container was never meant to run permanently |

With `REVIVE_SKIP_NO_RESTART_POLICY=true`, the restart policy works as an implicit opt-in: every service with `restart: unless-stopped`, `always` or `on-failure` is covered, while test containers started with a plain `docker run` are ignored. Make sure every long-running service has a `restart:` entry.

### Excluding a container

```yaml
services:
  my-service:
    labels:
      - revive.enable=false
```

```bash
docker run -d --label revive.enable=false my-image
```

**Note:** Revive cannot tell whether a container was stopped on purpose. A service you stop with `docker stop` or `docker compose stop` is started again on the next check unless it carries the opt-out label. Use `docker compose down` to take a stack offline.

---

## Logging

Example output:

```
[2026-12-06 09:47:56] [revive] starting with interval: 60s, skip containers without restart policy: true
[2026-12-06 09:52:56] [revive] restarting exited container: homeassistant
[2026-12-06 09:52:57] [revive] -> started homeassistant
```

- Logged: startup settings, every restart attempt and its result, invalid settings, and errors when the Docker socket is unreachable
- Not logged: skipped containers, so the log stays quiet between events
- Failures (`-> FAILED to start ...`) are written to stderr

---

## Healthcheck

The container reports `healthy` as long as it can reach the Docker API through the mounted socket. If the socket is missing or the daemon is not reachable, it turns `unhealthy`.

---

## Tags

| Tag | Description |
|---|---|
| `latest` | Current stable release |
| `001`, `002`, … | Fixed stable releases, for pinning a version |
| `beta`, `b001`, … | Pre-release builds for testing |

---

## Docker restart policies

Revive complements Docker's own restart policies, it does not replace them. A common pitfall:

`restart: on-failure` does **not** bring a container back after a host reboot or a Docker daemon restart (for example during a Docker package upgrade), because the daemon stops containers cleanly with exit code 0. Use `restart: unless-stopped` for long-running services.

Setting `"live-restore": true` in `/etc/docker/daemon.json` additionally keeps containers running while the daemon restarts.

---

## Security

Revive needs access to `/var/run/docker.sock`, which grants full control over the Docker host. Only run images you trust with this mount.

---

## License

MIT License
