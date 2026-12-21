#!/bin/bash
# shellcheck disable=SC1091
# Remove torrent by ID
# Usage: ./transmission-remove.sh <torrent-id> [--delete-data]

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=lib/common.sh
source "$SCRIPT_DIR/lib/common.sh"
load_scripts_env "$SCRIPT_DIR/.env"

if [ -z "$1" ]; then
    echo "Usage: $0 <torrent-id> [--delete-data]"
    echo "Example: $0 5"
    echo "Example: $0 5 --delete-data  (removes torrent AND deletes files)"
    exit 1
fi

TORRENT_ID="$1"
DELETE_DATA=false

if [ "$2" == "--delete-data" ]; then
    DELETE_DATA=true
fi

# Get session ID
SESSION=$(transmission_get_session)

if [ -z "$SESSION" ]; then
    echo "❌ Failed to get session ID"
    exit 1
fi

# Remove torrent
RESPONSE=$(transmission_rpc "$SESSION" "{\"method\":\"torrent-remove\",\"arguments\":{\"ids\":[$TORRENT_ID],\"delete-local-data\":$DELETE_DATA}}")

# Check result
if echo "$RESPONSE" | jq -e 'select(.result == "success")' > /dev/null 2>&1; then
    if [ "$DELETE_DATA" = true ]; then
        echo "✅ Removed torrent $TORRENT_ID and deleted files"
    else
        echo "✅ Removed torrent $TORRENT_ID (files kept)"
    fi
else
    echo "❌ Failed to remove torrent $TORRENT_ID"
    echo "$RESPONSE" | jq -r .result 2>/dev/null
    exit 1
fi
