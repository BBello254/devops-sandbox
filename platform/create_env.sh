#!/bin/bash
set -e

ENV_NAME=${1:-"sandbox"}
TTL=${2:-"1800"}

ENV_ID="env-$(date +%s%N | md5sum | head -c 8)"
echo "Creating environment: $ENV_ID"

SCRIPT_DIR="$(cd "$(dirname "$0")/.." && pwd)"
NGINX_CONTAINER=${NGINX_CONTAINER:-nginx-proxy}
STATE_FILE="$SCRIPT_DIR/envs/$ENV_ID.json"
NGINX_CONF="$SCRIPT_DIR/nginx/conf.d/$ENV_ID.conf"
LOG_DIR="$SCRIPT_DIR/logs/$ENV_ID"

docker build -t sandbox-app "$SCRIPT_DIR/demo-app" -f "$SCRIPT_DIR/demo-app/Dockerfile"
docker network create "$ENV_ID-net"

CONTAINER_ID=$(docker run -d \
  --name "$ENV_ID" \
  --network "$ENV_ID-net" \
  -l "sandbox.env=$ENV_ID" \
  -p 5000 \
  sandbox-app)

docker network connect "$ENV_ID-net" "$NGINX_CONTAINER" 2>/dev/null || true

CREATED_AT=$(date +%s)
TEMP_FILE=$(mktemp)
cat > "$TEMP_FILE" << EOF
{
  "id": "$ENV_ID",
  "name": "$ENV_NAME",
  "created_at": $CREATED_AT,
  "ttl": $TTL,
  "status": "running"
}
EOF
mv "$TEMP_FILE" "$STATE_FILE"

cat > "$NGINX_CONF" << EOF
server {
    listen 80;
    server_name $ENV_ID.localhost;
    location / {
        proxy_pass http://$ENV_ID:5000;
    }
}
EOF

NGINX_CONTAINER=${NGINX_CONTAINER:-nginx-proxy}

docker exec "$NGINX_CONTAINER" nginx -t
docker exec "$NGINX_CONTAINER" nginx -s reload
mkdir -p "$LOG_DIR"
docker logs -f "$CONTAINER_ID" >> "$LOG_DIR/app.log" 2>&1 &
echo $! > "$LOG_DIR/log_pid"

echo "   Environment ready!"
echo "   URL: http://$ENV_ID.localhost"
echo "   TTL: ${TTL}s"