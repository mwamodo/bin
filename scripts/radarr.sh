#!/bin/bash
# shellcheck disable=SC1091
# Radarr control — list movies, search, queue, calendar
# Usage: ./radarr.sh [command] [args...]
#
# Commands:
#   list                 List all movies in library
#   search <title>       Search for a movie by title
#   add <tmdb-id>        Add a movie by TMDB ID (HD-1080p, root folder, search on add)
#   queue                Show download queue
#   calendar [days]      Show upcoming releases (default 14 days)

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=.env
[ -f "$SCRIPT_DIR/.env" ] && source "$SCRIPT_DIR/.env"

URL="${RADARR_URL}"
KEY="${RADARR_API_KEY}"

api() {
    curl -sf -H "X-Api-Key: ${KEY}" "${URL}/api/v3/${1}" | jq -r "${2:-.}"
}

cmd="${1:-list}"
shift || true

case "$cmd" in
    list)
        echo "🎬 Radarr Library:"
        api "movie" '.[:50][] | "  \(if .hasFile then "✅" else "⬇️" end) \(.title) (\(.year)) [\(.id)]"' 2>/dev/null \
            || echo "❌ Failed to list movies"
        ;;
    search)
        title="${1:-}"
        [ -z "$title" ] && { echo "Usage: $0 search <title>"; exit 1; }
        echo "🔍 Searching Radarr for '$title':"
        encoded=$(python3 -c 'import urllib.parse,sys; print(urllib.parse.quote(sys.argv[1]))' "$title")
        api "movie/lookup?term=${encoded}" \
            '.[:10][] | "  [\(.tmdbId)] \(.title) (\(.year)) — \(.overview[0:80])..."' 2>/dev/null \
            || echo "❌ Search failed"
        ;;
    add)
        tmdb_id="${1:-}"
        [ -z "$tmdb_id" ] && { echo "Usage: $0 add <tmdb-id>"; exit 1; }
        movie=$(api "movie/lookup/tmdb?tmdbId=${tmdb_id}" '.' 2>/dev/null)
        title=$(echo "$movie" | jq -r '.title // "Unknown"')
        year=$(echo "$movie" | jq -r '.year // "?"')
        profile_id=$(api "qualityprofile" '.[] | select(.name=="HD-1080p") | .id' 2>/dev/null | head -1)
        [ -z "$profile_id" ] && profile_id=$(api "qualityprofile" '.[0].id' 2>/dev/null)
        root_folder=$(api "rootfolder" '.[0].path' 2>/dev/null)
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
        queue=$(api "queue" '(.records // .)[] | "  [\(.movieId)] \(.title // .movie.title) — \(.status) (\(.sizeleft) left)"' 2>/dev/null)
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
        api "calendar?start=${start}&end=${end}" \
            '.[:20][] | "  \(.title) (\(.year)) — \(.inCinemas[:10] // .digitalRelease[:10] // "TBA")"' 2>/dev/null \
            || echo "❌ Failed to get calendar"
        ;;
    *)
        echo "Usage: $0 {list|search|add|queue|calendar}"
        exit 1
        ;;
esac
