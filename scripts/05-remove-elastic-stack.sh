
#!/usr/bin/env bash
set -Eeuo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$ROOT/docker"

if [[ ! -f .env ]]; then
    echo "ERROR: Missing docker/.env"
    exit 1
fi

echo "WARNING: This will remove the Elasticsearch and Kibana containers."
echo "The Elasticsearch data volume will be preserved by default."
echo

read -r -p "Remove Elastic Stack containers? (y/N): " CONFIRM

if [[ ! "$CONFIRM" =~ ^[Yy]$ ]]; then
    echo "[+] Removal cancelled."
    exit 0
fi

echo
read -r -p "Do you also want to DELETE the Elasticsearch data volume? (y/N): " REMOVE_VOLUME

echo
echo "[+] Removing Elastic Stack containers..."

docker compose down

if [[ "$REMOVE_VOLUME" =~ ^[Yy]$ ]]; then
    echo
    echo "[!] Deleting Elasticsearch data volume..."

    VOLUME_NAME="$(docker compose config --volumes | grep -x 'elasticsearch_data' || true)"

    if [[ -n "$VOLUME_NAME" ]]; then
        PROJECT_NAME="$(docker compose config --format json | python3 -c 'import json,sys; print(json.load(sys.stdin).get("name", "docker"))')"
        FULL_VOLUME_NAME="${PROJECT_NAME}_${VOLUME_NAME}"

        if docker volume inspect "$FULL_VOLUME_NAME" >/dev/null 2>&1; then
            docker volume rm "$FULL_VOLUME_NAME"
            echo "[+] Elasticsearch data volume deleted: $FULL_VOLUME_NAME"
        else
            echo "ERROR: Volume not found: $FULL_VOLUME_NAME"
        fi
    else
        echo "ERROR: Could not identify Elasticsearch data volume."
        exit 1
    fi
else
    echo "[+] Elasticsearch data volume preserved."
fi

echo
echo "[+] Remaining containers:"
docker compose ps -a

echo
echo "[+] Removal completed."
