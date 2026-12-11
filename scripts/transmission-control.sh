#!/bin/bash
# shellcheck disable=SC1091
# Control torrents: pause, resume, or toggle by ID
# Usage: ./transmission-control.sh <pause|resume|toggle> [torrent-id|all]

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=lib/common.sh
source "$SCRIPT_DIR/lib/common.sh"
load_scripts_env "$SCRIPT_DIR/.env"

if [ -z "$1" ] || [[ ! "$1" =~ ^(pause|resume|toggle)$ ]]; then
    echo "Usage: $0 <pause|resume|toggle> [torrent-id|all]"
    echo "Examples:"
    echo "  $0 pause 5        # Pause torrent ID 5"
    echo "  $0 resume 5       # Resume torrent ID 5"
    echo "  $0 pause all      # Pause all torrents"
    echo "  $0 resume all     # Resume all torrents"
    exit 1
fi

ACTION="$1"
TARGET="${2:-}"

# Get session ID
SESSION=$(transmission_get_session)

if [ -z "$SESSION" ]; then
    echo "❌ Failed to get session ID"
    exit 1
fi

# Determine method and target
if [ "$TARGET" == "all" ]; then
    if [ "$ACTION" == "pause" ]; then
        METHOD="torrent-stop"
        echo "⏸️  Pausing all torrents..."
    elif [ "$ACTION" == "resume" ]; then
        METHOD="torrent-start"
        echo "▶️  Resuming all torrents..."
    else
        echo "❌ 'toggle' requires a specific torrent ID (use 'pause all' or 'resume all')" >&2
        exit 1
    fi
    JSON="{\"method\":\"$METHOD\",\"arguments\":{}}"
elif [ -n "$TARGET" ]; then
    if [ "$ACTION" == "pause" ]; then
        METHOD="torrent-stop"
        echo "⏸️  Pausing torrent $TARGET..."
    elif [ "$ACTION" == "resume" ]; then
        METHOD="torrent-start"
        echo "▶️  Resuming torrent $TARGET..."
    else
        # Toggle - check current status first
        STATUS=$(transmission_rpc "$SESSION" "{\"method\":\"torrent-get\",\"arguments\":{\"ids\":[$TARGET],\"fields\":[\"status\"]}}" | \
            jq -r '.arguments.torrents[0].status // empty')
        if [ -z "$STATUS" ]; then
            echo "❌ Torrent $TARGET not found" >&2
            exit 1
        fi
        if [ "$STATUS" == "0" ]; then
            METHOD="torrent-start"
            echo "▶️  Resuming torrent $TARGET..."
        else
            METHOD="torrent-stop"
            echo "⏸️  Pausing torrent $TARGET..."
        fi
    fi
    JSON="{\"method\":\"$METHOD\",\"arguments\":{\"ids\":[$TARGET]}}"
else
    echo "❌ Please specify a torrent ID or 'all'"
    exit 1
fi

# Execute
RESPONSE=$(transmission_rpc "$SESSION" "$JSON")

if echo "$RESPONSE" | jq -e 'select(.result == "success")' > /dev/null 2>&1; then
    echo "✅ Done"
else
    echo "❌ Failed"
    echo "$RESPONSE" | jq -r '.result' 2>/dev/null
    exit 1
fi
