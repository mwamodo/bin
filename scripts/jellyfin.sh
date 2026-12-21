#!/bin/bash
# shellcheck disable=SC1091
# Jellyfin control — status, libraries, scan, search, playback
# Usage: ./jellyfin.sh [command] [args...]
#
# Commands:
#   status                 Show active sessions (who's watching)
#   libraries              List all media libraries
#   scan [library-id]      Scan all libraries, or one library if an id is given
#   search <query>         Search across all libraries
#   latest [limit]         Show recently added items (default 10)

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=lib/common.sh
source "$SCRIPT_DIR/lib/common.sh"
load_scripts_env "$SCRIPT_DIR/.env"

URL="${JELLYFIN_URL}"
KEY="${JELLYFIN_API_KEY}"

api() {
    jellyfin_api "$1" "${2:-.}"
}

# POST to a Jellyfin path and fail if the response is not 2xx.
# /Library/Refresh and /Items/{id}/Refresh typically return 204.
post_refresh() {
    local path="$1"
    local code
    code=$(curl -sS -o /dev/null -w "%{http_code}" -X POST "${URL}${path}" \
        -H "X-MediaBrowser-Token: ${KEY}")
    if [[ ! "$code" =~ ^20 ]]; then
        echo "❌ Refresh failed (HTTP ${code})"
        return 1
    fi
}

cmd="${1:-status}"
shift || true

case "$cmd" in
    status)
        echo "🎬 Active Jellyfin Sessions:"
        sessions=$(api "Sessions" '.[] | select(.NowPlayingItem != null) | "  \(.UserName) on \(.DeviceName) → \(.NowPlayingItem.SeriesName // .NowPlayingItem.Name)\(if .NowPlayingItem.SeriesName then " — " + .NowPlayingItem.Name else "" end) [\(((.PlayState.PositionTicks // 0) / 10000000 / 60 | floor))m in, \(if .PlayState.IsPaused then "paused" else "playing" end)]"' 2>/dev/null) \
            || fail "Failed to reach Jellyfin"
        if [ -z "$sessions" ]; then
            echo "  🍿 No one is watching anything right now"
        else
            echo "$sessions"
        fi
        ;;
    libraries)
        echo "📚 Jellyfin Libraries:"
        api "Library/VirtualFolders" '.[] | "  [\(.ItemId)] \(.Name) — \(.CollectionType // "mixed")"' 2>/dev/null \
            || fail "Failed to list libraries"
        ;;
    scan)
        lib_id="${1:-}"
        if [ -z "$lib_id" ]; then
            echo "🔄 Scanning all libraries..."
            post_refresh "/Library/Refresh"
        else
            echo "🔄 Scanning library $lib_id..."
            post_refresh "/Items/${lib_id}/Refresh?Recursive=true&metadataRefreshMode=Default&imageRefreshMode=Default"
        fi
        echo "✅ Scan triggered"
        ;;
    search)
        query="${1:-}"
        [ -z "$query" ] && { echo "Usage: $0 search <query>"; exit 1; }
        q_enc=$(url_encode "$query")
        echo "🔍 Searching Jellyfin for '$query':"
        items=$(api "Items?searchTerm=${q_enc}&recursive=true&includeItemTypes=Movie,Series,Episode" \
            '.Items[] | "  [\(.Id)] \(.Type): \(.Name) (\(.ProductionYear // "?"))" + (if .SeriesName then " — S\(.ParentIndexNumber)E\(.IndexNumber)" else "" end)' 2>/dev/null) \
            || fail "Search failed"
        if [ -z "$items" ]; then
            echo "  (no results)"
        else
            echo "$items" | head -20
        fi
        ;;
    latest)
        limit="${1:-10}"
        echo "🆕 Recently Added (last $limit):"
        api "Items?SortBy=DateCreated&SortOrder=Descending&recursive=true&includeItemTypes=Movie,Series,Episode&Limit=${limit}" \
            '.Items[] | "  \(.Type): \(.Name) (\(.ProductionYear // "?"))"' 2>/dev/null \
            || fail "Failed to list recent items"
        ;;
    *)
        echo "Usage: $0 {status|libraries|scan|search|latest}"
        exit 1
        ;;
esac
