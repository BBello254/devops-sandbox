#!/bin/bash
set -e

ENV_ID=""
MODE=""

while [[ "$#" -gt 0 ]]; do
    case $1 in
        --env) ENV_ID="$2"; shift ;;
        --mode) MODE="$2"; shift ;;
    esac
    shift
done

if [[ "$ENV_ID" == "nginx-proxy" || "$ENV_ID" == "cleanup-daemon" ]]; then
    echo "❌ Cannot simulate outage on system containers!"
    exit 1
fi

if [ -z "$ENV_ID" ] || [ -z "$MODE" ]; then
    echo "Usage: simulate_outage.sh --env <env-id> --mode <crash|pause|network|recover|stress>"
    exit 1
fi

SCRIPT_DIR="$(cd "$(dirname "$0")/.." && pwd)"

case $MODE in
    crash)
        echo "Crashing $ENV_ID..."
        docker kill "$ENV_ID"
        ;;
    pause)
        echo "Pausing $ENV_ID..."
        docker pause "$ENV_ID"
        ;;
    network)
        echo "Disconnecting $ENV_ID from network..."
        docker network disconnect "$ENV_ID-net" "$ENV_ID"
        ;;
    recover)
        echo "Recovering $ENV_ID..."
        docker unpause "$ENV_ID" 2>/dev/null || true
        docker network connect "$ENV_ID-net" "$ENV_ID" 2>/dev/null || true
        docker start "$ENV_ID" 2>/dev/null || true
        ;;
    stress)
        echo "Stressing $ENV_ID..."
        docker exec "$ENV_ID" sh -c "command -v stress-ng >/dev/null 2>&1 && stress-ng --cpu 2 --timeout 60s || echo 'stress-ng not installed in container'"
        ;;
    *)
        echo "Unknown mode: $MODE"
        exit 1
        ;;
esac

echo "Outage simulation ($MODE) applied to $ENV_ID"