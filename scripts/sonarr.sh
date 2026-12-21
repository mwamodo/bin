#!/bin/bash
# shellcheck disable=SC1091
# Sonarr control — list series, search, queue, calendar, episodes
# Usage: ./sonarr.sh [command] [args...]
#
# Commands:
#   list [limit]                   List TV series in library (first 50 by default)
#   search <title>                 Search for a series
#   episodes <series-id> [limit]   List episodes for a series (first 50 by default)
#   queue                          Show download queue
#   calendar [days]                Show upcoming episodes (default 14 days)
#
# A list that is cut short ends with a line saying how many items were left out.

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=lib/common.sh
source "$SCRIPT_DIR/lib/common.sh"
load_scripts_env "$SCRIPT_DIR/.env"

URL="${SONARR_URL}"
KEY="${SONARR_API_KEY}"

api() {
    arr_api "$URL" "$KEY" "api/v3" "$1" "${2:-.}"
}

cmd="${1:-list}"
shift || true

case "$cmd" in
    list)
        limit="${1:-50}"
        require_number "$limit" "Usage: $0 list [limit]"
        echo "📺 Sonarr Library:"
        LIMIT="$limit" api "series" "$JQ_LIMITED"'sort_by(.title) | limited("  \(.title) — \(.statistics.episodeFileCount)/\(.statistics.episodeCount) eps | next: \(.nextAiring // "—") | status: \(.status)")' 2>/dev/null \
            || fail "Failed to list series"
        ;;
    search)
        title="${1:-}"
        [ -z "$title" ] && { echo "Usage: $0 search <title>"; exit 1; }
        echo "🔍 Searching Sonarr for '$title':"
        encoded=$(url_encode "$title")
        api "series/lookup?term=${encoded}" \
            '.[:10][] | "  [\(.tvdbId)] \(.title) (\(.year)) — \(.seasons | length) seasons — \(.overview[0:80])..."' 2>/dev/null \
            || fail "Search failed"
        ;;
    episodes)
        sid="${1:-}"
        [ -z "$sid" ] && { echo "Usage: $0 episodes <series-id> [limit]"; echo "  (use 'list' to find series IDs)"; exit 1; }
        limit="${2:-50}"
        require_number "$limit" "Usage: $0 episodes <series-id> [limit]"
        series_name=$(api "series/$sid" '.title' 2>/dev/null) || fail "Failed to load series $sid"
        echo "📺 Episodes: $series_name"
        LIMIT="$limit" api "episode?seriesId=$sid" \
            "$JQ_LIMITED"'limited("  S\(.seasonNumber|tostring|if length==1 then "0"+. else . end)E\(.episodeNumber|tostring|if length==1 then "0"+. else . end) — \(.title // "TBA") \(if .hasFile then "✅" elif .airDateUtc == null or (.airDateUtc | fromdateiso8601) > now then "⏳" else "⬇️" end) \(.airDateUtc[:10] // "TBA")")' 2>/dev/null \
            || fail "Failed to list episodes"
        ;;
    queue)
        echo "📥 Sonarr Download Queue:"
        queue=$(api "queue?includeSeries=true&includeEpisode=true" '(.records // .)[] | "  [\(.seriesId)] \(.series.title) — S\(.episode.seasonNumber)E\(.episode.episodeNumber) \(.episode.title) — \(.status)"' 2>/dev/null) \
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
        echo "📅 Sonarr Calendar ($start → $end):"
        LIMIT=20 api "calendar?start=${start}&end=${end}&includeSeries=true" \
            "$JQ_LIMITED"'limited("  \(.series.title) — S\(.seasonNumber)E\(.episodeNumber) \(.title) — \(.airDateUtc[:10])")' 2>/dev/null \
            || fail "Failed to get calendar"
        ;;
    *)
        echo "Usage: $0 {list [limit]|search <title>|episodes <series-id> [limit]|queue|calendar [days]}"
        exit 1
        ;;
esac
