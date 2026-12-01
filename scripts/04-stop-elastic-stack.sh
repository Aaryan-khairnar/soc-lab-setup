
#!/usr/bin/env bash
set -Eeuo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$ROOT/docker"

if [[ ! -f .env ]]; then
    echo "ERROR: Missing docker/.env"
    exit 1
fi

echo "[+] Stopping Elasticsearch and Kibana..."

docker compose stop

echo
echo "[+] Current container status:"
docker compose ps -a

echo
echo "[+] Elastic Stack stopped."
echo "[+] Elasticsearch data volume has been preserved."
