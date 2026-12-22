#!/usr/bin/env bash
# Checks that a NUT image starts in both roles. Needs no UPS and can't power
# anything off: DRY_RUN is on, and the containers get no USB or D-Bus access.
#
# Usage: smoke-test.sh <image>
set -euo pipefail

image=${1:?usage: smoke-test.sh <image>}
prefix=nut-smoke-$$
secrets=$(mktemp -d)

cleanup() {
  docker rm -f "$prefix-server" "$prefix-client" >/dev/null 2>&1 || true
  rm -rf "$secrets"
}
trap cleanup EXIT

echo test > "$secrets/nut_monitor_password"
echo test > "$secrets/ntfy_token"

for role in server client; do
  # 192.0.2.1 is a documentation address: the client never finds a server.
  docker run -d --name "$prefix-$role" -v "$secrets:/run/secrets:ro" \
    -e ROLE="$role" -e HOST_LABEL=smoke-test -e DRY_RUN=true \
    -e UPS_VENDORID=09ae -e UPS_HOST=192.0.2.1 \
    -e NTFY_URL=http://127.0.0.1:9 -e NTFY_TOPIC=smoke-test \
    "$image" >/dev/null
done

# Long enough for a daemon that fails at startup to take its container down.
sleep 15

failed=0
for role in server client; do
  if [[ $(docker inspect -f '{{.State.Running}}' "$prefix-$role") == true ]] \
    && docker exec "$prefix-$role" pgrep upsmon >/dev/null; then
    echo "ok: $role is running"
  else
    echo "FAILED: $role"
    docker logs "$prefix-$role" 2>&1 | tail -40
    failed=1
  fi
done

if docker exec "$prefix-server" upsc -l localhost 2>/dev/null | grep -qx ups; then
  echo "ok: upsd serves the ups"
else
  echo "FAILED: upsd doesn't list the ups"
  docker logs "$prefix-server" 2>&1 | tail -40
  failed=1
fi
exit "$failed"
