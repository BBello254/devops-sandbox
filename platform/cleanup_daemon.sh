#!/bin/bash

SCRIPT_DIR="$(cd "$(dirname "$0")/.." && pwd)"
mkdir -p "$SCRIPT_DIR/logs"

echo "$(date): Cleanup daemon started" >> "$SCRIPT_DIR/logs/cleanup.log"

while true; do
    for STATE_FILE in "$SCRIPT_DIR/envs/"*.json; do
        [ -f "$STATE_FILE" ] || continue

        ENV_ID=$(python3 -c "import json; d=json.load(open('$STATE_FILE')); print(d['id'])")
        CREATED_AT=$(python3 -c "import json; d=json.load(open('$STATE_FILE')); print(d['created_at'])")
        TTL=$(python3 -c "import json; d=json.load(open('$STATE_FILE')); print(d['ttl'])")

        NOW=$(date +%s)
        EXPIRES_AT=$((CREATED_AT + TTL))

        if [ "$NOW" -gt "$EXPIRES_AT" ]; then
            echo "$(date): Expiring $ENV_ID" >> "$SCRIPT_DIR/logs/cleanup.log"
            bash "$SCRIPT_DIR/platform/destroy_env.sh" "$ENV_ID" >> "$SCRIPT_DIR/logs/cleanup.log" 2>&1
        fi
    done
    sleep 60
done