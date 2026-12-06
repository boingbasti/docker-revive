FROM alpine:3.25

# ---- Minimal required tools ----
RUN apk add --no-cache docker-cli

# Copy revive script
COPY revive.sh /usr/local/bin/revive.sh
RUN chmod +x /usr/local/bin/revive.sh

# Healthcheck: healthy only if the Docker API is reachable through the socket
HEALTHCHECK --interval=30s --timeout=5s --start-period=10s --retries=3 \
  CMD ["docker", "version", "--format", "{{.Server.Version}}"]

# Set default command
CMD ["/usr/local/bin/revive.sh"]
