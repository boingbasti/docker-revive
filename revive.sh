#!/bin/sh
# Revive: periodically restarts Docker containers in status "exited".

log() { echo "[$(date '+%Y-%m-%d %H:%M:%S')] [revive] $*"; }
err() { log "$@" >&2; }

# ---- Configuration ----
INTERVAL="${REVIVE_INTERVAL:-60}"
case "$INTERVAL" in
  ''|*[!0-9]*) err "invalid REVIVE_INTERVAL '$INTERVAL', using default 60s"; INTERVAL=60 ;;
esac
if [ "$INTERVAL" -lt 1 ]; then
  err "REVIVE_INTERVAL must be at least 1, using default 60s"
  INTERVAL=60
fi

SKIP_NO_POLICY="${REVIVE_SKIP_NO_RESTART_POLICY:-false}"
case "$SKIP_NO_POLICY" in
  true|false) ;;
  *) err "invalid REVIVE_SKIP_NO_RESTART_POLICY '$SKIP_NO_POLICY', using false"; SKIP_NO_POLICY=false ;;
esac

# Exit immediately on docker stop instead of waiting for SIGKILL.
trap 'log "stop signal received, exiting"; exit 0' TERM INT

log "starting with interval: ${INTERVAL}s, skip containers without restart policy: ${SKIP_NO_POLICY}"

# ---- Main loop ----
while true; do
  if ids=$(docker ps -a -q -f status=exited 2>&1); then
    for c in $ids; do
      # One inspect call per container; skip it if it vanished in the meantime.
      info=$(docker inspect -f '{{.Name}}|{{.HostConfig.AutoRemove}}|{{.HostConfig.RestartPolicy.Name}}|{{index .Config.Labels "revive.enable"}}' "$c" 2>/dev/null) || continue
      IFS='|' read -r name auto_remove policy enabled <<EOF
$info
EOF
      name="${name#/}"

      # Skipped silently, otherwise every interval would log the same lines again.
      [ "$auto_remove" = "true" ] && continue                          # run-once containers (--rm)
      [ "$enabled" = "false" ] && continue                             # opt-out label revive.enable=false
      [ "$SKIP_NO_POLICY" = "true" ] && [ "$policy" = "no" ] && continue

      log "restarting exited container: $name"
      if docker start "$c" >/dev/null; then
        log "-> started $name"
      else
        err "-> FAILED to start $name"
      fi
    done
  else
    err "cannot list containers (is /var/run/docker.sock mounted?): $ids"
  fi

  # Background sleep + wait so the TERM trap fires without delay.
  sleep "$INTERVAL" &
  wait $!
done
