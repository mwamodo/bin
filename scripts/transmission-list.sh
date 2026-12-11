#!/bin/bash
# shellcheck disable=SC1091
# List all torrents with status, progress, and speed

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=lib/common.sh
source "$SCRIPT_DIR/lib/common.sh"
load_scripts_env "$SCRIPT_DIR/.env"

# Get session ID
SESSION=$(transmission_get_session)

if [ -z "$SESSION" ]; then
    echo "❌ Failed to get session ID"
    exit 1
fi

# Get torrent list
RESPONSE=$(transmission_rpc "$SESSION" '{"method":"torrent-get","arguments":{"fields":["id","name","status","percentDone","rateDownload","rateUpload","eta","error","errorString"]}}')

# Parse and display
echo "$RESPONSE" | jq -r '
    .arguments.torrents[] |
    (if .status == 0 then "⏸️  PAUSED"
    elif .status == 4 then "⬇️  DOWNLOADING"
    elif .status == 6 then "✅ SEEDING"
    else "❓ UNKNOWN"
    end) as $statusIcon |
    "\($statusIcon) [\(.id)] \(.name)\n   Progress: \((.percentDone * 100) | floor)% | Down: \((.rateDownload / 1024) | floor)KB/s | Up: \((.rateUpload / 1024) | floor)KB/s"
' 2>/dev/null || echo "❌ Failed to parse torrent list"
