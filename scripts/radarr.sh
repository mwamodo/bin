#!/bin/bash
# shellcheck disable=SC1091
# Radarr control — list movies, search, queue, calendar
# Usage: ./radarr.sh [command] [args...]
#
# Commands:
#   list [limit]         List movies in library (first 50 by default)
#   search <title>       Search for a movie by title
#   add <tmdb-id>        Add a movie by TMDB ID (HD-1080p, root folder, search on add)
#   queue                Show download queue
#   calendar [days]      Show upcoming releases (default 14 days)
#
# A list that is cut short ends with a line saying how many items were left out.

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=lib/common.sh
source "$SCRIPT_DIR/lib/common.sh"
load_scripts_env "$SCRIPT_DIR/.env"

URL="${RADARR_URL}"
KEY="${RADARR_API_KEY}"

api() {
    arr_api "$URL" "$KEY" "api/v3" "$1" "${2:-.}"
}

cmd="${1:-list}"
shift || true

case "$cmd" in
    list)
        limit="${1:-50}"
        require_number "$limit" "Usage: $0 list [limit]"
        echo "🎬 Radarr Library:"
        LIMIT="$limit" api "movie" "$JQ_LIMITED"'limited("  \(if .hasFile then "✅" else "⬇️" end) \(.title) (\(.year)) [\(.id)]")' 2>/dev/null \
            || fail "Failed to list movies"
        ;;
    search)
        title="${1:-}"
        [ -z "$title" ] && { echo "Usage: $0 search <title>"; exit 1; }
        echo "🔍 Searching Radarr for '$title':"
        encoded=$(url_encode "$title")
        api "movie/lookup?term=${encoded}" \
            '.[:10][] | "  [\(.tmdbId)] \(.title) (\(.year)) — \(.overview[0:80])..."' 2>/dev/null \
            || fail "Search failed"
        ;;
    add)
        tmdb_id="${1:-}"
        [ -z "$tmdb_id" ] && { echo "Usage: $0 add <tmdb-id>"; exit 1; }
        require_number "$tmdb_id" "Usage: $0 add <tmdb-id>"
        movie=$(api "movie/lookup/tmdb?tmdbId=${tmdb_id}" '.' 2>/dev/null) || fail "Lookup failed for TMDB id $tmdb_id"
        title=$(echo "$movie" | jq -r '.title // "Unknown"')
        year=$(echo "$movie" | jq -r '.year // "?"')
        # HD-1080p when Radarr has it, otherwise its first profile
        profile_id=$(api "qualityprofile" '(map(select(.name == "HD-1080p"))[0] // .[0]).id // empty' 2>/dev/null) \
            || fail "Failed to list quality profiles"
        root_folder=$(api "rootfolder" '.[0].path // empty' 2>/dev/null) || fail "Failed to list root folders"
        [ -n "$profile_id" ] || fail "Radarr has no quality profile"
        [ -n "$root_folder" ] || fail "Radarr has no root folder"
        echo "📥 Adding '$title ($year)' [TMDB:$tmdb_id]..."
        result=$(curl -s -X POST "${URL}/api/v3/movie" \
            -H "X-Api-Key: ${KEY}" \
            -H "Content-Type: application/json" \
            -d "{\"tmdbId\":$tmdb_id,\"qualityProfileId\":$profile_id,\"rootFolderPath\":\"$root_folder\",\"monitored\":true,\"addOptions\":{\"searchForMovie\":true}}")
        if echo "$result" | jq -e '.id' >/dev/null 2>&1; then
            echo "✅ Added: $(echo "$result" | jq -r '.title')"
        else
            echo "❌ Failed to add movie"
            echo "$result" | jq -r 'if type == "array" then (.[0].errorMessage // "unknown error") else (.message // "unknown error") end' 2>/dev/null
        fi
        ;;
    queue)
        echo "📥 Radarr Download Queue:"
        queue=$(api "queue" '(.records // .)[] | "  [\(.movieId)] \(.title // .movie.title) — \(.status) (\(.sizeleft) left)"' 2>/dev/null) \
            || fail "Failed to get queue"
        if [ -z "$queue" ]; then
            echo "  (empty)"
        else
            echo "$queue"
        fi
        ;;
    calendar)
        days="${1:-14}"
        start=$(date -u +%Y-%m-%d)
        end=$(date -u -d "+${days} days" +%Y-%m-%d)
        echo "📅 Radarr Calendar ($start → $end):"
        LIMIT=20 api "calendar?start=${start}&end=${end}" \
            "$JQ_LIMITED"'limited("  \(.title) (\(.year)) — \(.inCinemas[:10] // .digitalRelease[:10] // "TBA")")' 2>/dev/null \
            || fail "Failed to get calendar"
        ;;
    *)
        echo "Usage: $0 {list [limit]|search <title>|add <tmdb-id>|queue|calendar [days]}"
        exit 1
        ;;
esac
