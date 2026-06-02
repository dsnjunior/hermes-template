# Hermes Agent — Railway deployment image
#
# We extend the official published image so we inherit its s6-overlay
# entrypoint (`/init` -> docker/main-wrapper.sh), which MUST stay PID 1:
# it runs the cont-init.d scripts (chown of /opt/data, profile reconcile,
# dashboard toggle) before any service starts. We only override the CMD so
# the container boots straight into the gateway.
#
# If the published image is ever unavailable, swap the FROM line for a
# local build:  FROM hermes-agent   (after `docker build -t hermes-agent`
# from the cloned repo at ~/.hermes/hermes-agent).
# Pinned for reproducible deploys. Bump deliberately; `latest`/`main` also exist.
FROM nousresearch/hermes-agent:v2026.5.29.2

# Run as the long-lived gateway. The inherited ENTRYPOINT (/init) prepends
# s6, so the effective command is the same as docker-compose's
# `command: ["gateway", "run"]`.
CMD ["gateway", "run"]
