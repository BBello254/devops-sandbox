#!/bin/bash
set -e

ENV_ID=$1
if [ -z "$ENV_ID" ]; then
    echo "Usage: destroy_env.sh <env-id>"
    exit 1
fi
echo "Destroying environment: $ENV_ID"

SCRIPT_DIR="$(cd "$(dirname "$0")/.." && pwd)"
NGINX_CONTAINER=${NGINX_CONTAINER:-nginx-proxy}
STATE_FILE="$SCRIPT_DIR/envs/$ENV_ID.json"
NGINX_CONF="$SCRIPT_DIR/nginx/conf.d/$ENV_ID.conf"
LOG_DIR="$SCRIPT_DIR/logs/$ENV_ID"

if [ -f "$LOG_DIR/log_pid" ]; then
    kill $(cat "$LOG_DIR/log_pid") 2>/dev/null || true
fi

docker ps -q --filter "label=sandbox.env=$ENV_ID" | xargs -r docker stop
docker ps -aq --filter "label=sandbox.env=$ENV_ID" | xargs -r docker rm


docker network rm "$ENV_ID-net" 2>/dev/null || true

rm -f "$NGINX_CONF"
docker exec "$NGINX_CONTAINER" nginx -t
docker exec "$NGINX_CONTAINER" nginx -s reload

mkdir -p "$SCRIPT_DIR/logs/archived/$ENV_ID"
mv "$LOG_DIR" "$SCRIPT_DIR/logs/archived/$ENV_ID" 2>/dev/null || true

rm -f "$STATE_FILE"
echo "Environment $ENV_ID destroyed!"