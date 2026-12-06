# Revive - Minimalist Docker Container Watcher

Revive automatically monitors all **stopped Docker containers** on your host and restarts them. Perfect for ensuring critical services always stay running.

---

## Features

- Minimal, multi-architecture container
- Monitors **all containers** with status `exited`
- Automatically restarts stopped containers
- Opt-out per container via label `revive.enable=false`
- Optionally ignores containers without a restart policy
- Ignores run-once containers started with `--rm`
- Logs only on restarts, with date & time
- Built-in healthcheck (checks Docker API access)
- Stops immediately on `docker stop`
- Multi-arch support: `amd64`, `arm64`, `arm/v7`
- Configurable check interval via environment variable

---

## Usage

### Docker CLI

```bash
docker run -d \
  --name revive \
  -v /var/run/docker.sock:/var/run/docker.sock \
  -v /etc/localtime:/etc/localtime:ro \
  -e REVIVE_INTERVAL=60 \
  boingbasti/revive:latest
```

### Environment variables

| Variable | Default | Description |
|---|---|---|
| `REVIVE_INTERVAL` | `60` | Check interval in seconds. Must be an integer ≥ 1; invalid values fall back to 60. |
| `REVIVE_SKIP_NO_RESTART_POLICY` | `false` | If `true`, containers with restart policy `no` (e.g. test or one-off containers) are never restarted. |

### Excluding containers

Add the label `revive.enable=false` to any container Revive should leave alone:

```bash
docker run -d --label revive.enable=false my-image
```

```yaml
services:
  my-service:
    labels:
      - revive.enable=false
```

Containers started with `--rm` (AutoRemove) are always ignored.

---

### Docker Compose / Portainer Stack

```yaml
services:
  revive:
    image: boingbasti/revive:latest
    container_name: docker-revive
    restart: always
    environment:
      - REVIVE_INTERVAL=60
    volumes:
      - /var/run/docker.sock:/var/run/docker.sock
      - /etc/localtime:/etc/localtime:ro
```

---

## Logging

- Logs are printed on startup and **whenever a stopped container is restarted**; skipped containers are not logged
- Timestamps in format `YYYY-MM-DD HH:MM:SS`

---

## Note: Docker restart policies

Before relying on Revive, check your containers' restart policies. `restart: on-failure` does **not** bring a container back after a host reboot or a Docker daemon restart (e.g. during a Docker package upgrade), because containers are stopped cleanly with exit code 0. Use `restart: unless-stopped` for long-running services. Setting `"live-restore": true` in `/etc/docker/daemon.json` additionally keeps containers running while the daemon restarts.

Revive acts as a safety net for everything those mechanisms miss.

---

## License

- MIT License, open source

