
#!/usr/bin/env bash
set -Eeuo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$ROOT/docker"

if [[ ! -f .env ]]; then
    echo "ERROR: Missing docker/.env"
    echo "Copy .env.example to .env and configure it."
    exit 1
fi

if ! command -v docker >/dev/null 2>&1; then
    echo "ERROR: Docker is not installed or not in PATH."
    exit 1
fi

if ! docker info >/dev/null 2>&1; then
    echo "ERROR: Docker daemon is not running or accessible."
    exit 1
fi

echo "[+] Checking existing Elastic Stack containers..."

for container in elasticsearch kibana fleet-server; do
    if docker container inspect "$container" >/dev/null 2>&1; then
        echo "[+] Found existing container: $container"
    else
        echo "[+] Container does not exist yet: $container"
    fi
done

echo
echo "[+] Starting Elastic Stack..."

docker compose up -d

echo
echo "[+] Waiting for Kibana..."

KIBANA_URL="http://127.0.0.1:5601/api/status"
KIBANA_READY=false

for attempt in $(seq 1 60); do
    if curl -fsS "$KIBANA_URL" >/dev/null 2>&1; then
        KIBANA_READY=true
        break
    fi
    sleep 5
done

echo
echo "[+] Checking Fleet Server..."

FLEET_URL="https://100.90.48.99:8220/api/status"
FLEET_READY=false

for attempt in $(seq 1 30); do
    FLEET_STATUS="$(curl -ksS "$FLEET_URL" 2>/dev/null || true)"

    if [[ "$FLEET_STATUS" == *'"status":"HEALTHY"'* ]]; then
        FLEET_READY=true
        break
    fi

    sleep 5
done

echo
echo "[+] Container status:"
docker compose ps

echo
echo "[+] Recent container logs:"
LOGS="$(docker compose logs --tail=100 --no-color 2>&1)"
printf '%s\n' "$LOGS"

echo
echo "[+] Checking for errors..."

if printf '%s\n' "$LOGS" |
    grep -Ei '"log.level"[[:space:]]*:[[:space:]]*"(ERROR|FATAL)"|(^|[[:space:]])(ERROR|FATAL)([[:space:]:]|$)'; then
    echo "WARNING: Error messages found in recent logs."
else
    echo "[+] No ERROR or FATAL messages found."
fi

echo

if [[ "$KIBANA_READY" == true ]]; then
    echo "[+] Kibana is HEALTHY: $KIBANA_URL"
else
    echo "ERROR: Kibana did not become reachable within 5 minutes."
    exit 1
fi

if [[ "$FLEET_READY" == true ]]; then
    echo "[+] Fleet Server is HEALTHY:"
    echo "$FLEET_STATUS"
else
    echo "ERROR: Fleet Server did not become healthy within 2.5 minutes."
    exit 1
fi

echo
echo "[+] Elastic Stack is running."
echo "[+] Access Kibana at: http://100.90.48.99:5601"
