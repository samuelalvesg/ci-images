#!/usr/bin/env bash
# Docker for the [DatabaseFact] tests (Testcontainers: postgres:16-alpine) and for building the ci-images images. The
# daemon does not survive between sessions, so this module also installs `start-docker`, which can run again at the
# start of any session.
set -euo pipefail
. "$(dirname "${BASH_SOURCE[0]}")/lib.sh"  # bundle:skip
SETUP_MODULE=docker

START_DOCKER="${START_DOCKER:-1}"   # 0: install only, do not start the daemon now

command -v dockerd >/dev/null || apt_install docker.io

$SUDO tee /usr/local/bin/start-docker >/dev/null <<'STARTDOCKER'
#!/usr/bin/env bash
set -uo pipefail
SUDO=""; [ "$(id -u)" -ne 0 ] && SUDO="sudo"
if ! docker info >/dev/null 2>&1; then
  $SUDO nohup dockerd >/tmp/dockerd.log 2>&1 &
  for _ in $(seq 1 30); do docker info >/dev/null 2>&1 && break; sleep 1; done
fi
docker info >/dev/null 2>&1 || { echo "dockerd did not start; see /tmp/dockerd.log" >&2; exit 1; }
echo "dockerd ok"
# The image is a cache for the [DatabaseFact] tests, not a requirement: Testcontainers pulls it again when missing.
docker pull -q postgres:16-alpine >/dev/null 2>&1 && echo "postgres:16-alpine ok" \
  || echo "warning: pulling postgres:16-alpine failed (Docker Hub down or pull limit); the tests try again" >&2
STARTDOCKER
$SUDO chmod +x /usr/local/bin/start-docker

if [ "$START_DOCKER" = "1" ]; then
  start-docker || log "start-docker failed (not critical); run 'start-docker' at the start of the session"
fi
