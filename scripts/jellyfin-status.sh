#!/bin/bash
# shellcheck disable=SC1091
# Check who's watching Jellyfin on lab
# Usage: ./jellyfin-status.sh

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=lib/common.sh
source "$SCRIPT_DIR/lib/common.sh"
load_scripts_env "$SCRIPT_DIR/.env"

sessions=$(curl -sfS --max-time 10 -H "X-MediaBrowser-Token: ${JELLYFIN_API_KEY}" "${JELLYFIN_URL}/Sessions")
if [ -z "$sessions" ]; then
    echo "Empty response from Jellyfin" >&2
    exit 1
fi

# Check for active playback
active=$(printf '%s' "$sessions" | jq -r 'if type != "array" then error("expected JSON array") else .[] | select(.NowPlayingItem != null) | "\(.UserName) on \(.DeviceName) → \(.NowPlayingItem.SeriesName // .NowPlayingItem.Name)\(if .NowPlayingItem.SeriesName then " - " + .NowPlayingItem.Name else "" end) [\(((.PlayState.PositionTicks // 0) / 10000000 / 60 | floor))m in, \(if .PlayState.IsPaused then "paused" else "playing" end)]" end')

if [ -z "$active" ]; then
    echo "🍿 No one is watching anything right now"
else
    echo "🎬 Active Jellyfin Sessions:"
    echo "$active"
fi
