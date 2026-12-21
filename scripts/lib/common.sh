#!/bin/bash
# Shared helpers for lab/media scripts under scripts/.
# Source with: source "$SCRIPT_DIR/lib/common.sh"

# Safely load KEY=VALUE pairs from scripts/.env without executing arbitrary code.
# Already-exported environment variables take precedence so callers can override.
load_scripts_env() {
    local env_file="${1:-${SCRIPT_DIR:-$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)}/.env}"
    [ -r "$env_file" ] || return 0

    local line key val
    while IFS= read -r line || [ -n "$line" ]; do
        line="${line%$'\r'}"
        [[ "$line" =~ ^[[:space:]]*$ ]] && continue
        [[ "$line" =~ ^[[:space:]]*# ]] && continue

        line="${line#"${line%%[![:space:]]*}"}"
        if [[ "$line" =~ ^export[[:space:]]+ ]]; then
            line="${line#export}"
            line="${line#"${line%%[![:space:]]*}"}"
        fi
        [[ "$line" == *=* ]] || continue

        key="${line%%=*}"
        val="${line#*=}"
        key="${key#"${key%%[![:space:]]*}"}"
        key="${key%"${key##*[![:space:]]}"}"
        val="${val#"${val%%[![:space:]]*}"}"

        [[ "$key" =~ ^[A-Za-z_][A-Za-z0-9_]*$ ]] || continue

        if [[ "$val" == \"*\" && ${#val} -ge 2 ]]; then
            val="${val:1:${#val}-2}"
        elif [[ "$val" == \'*\' && ${#val} -ge 2 ]]; then
            val="${val:1:${#val}-2}"
        else
            val="${val%%[[:space:]]#*}"
            val="${val%"${val##*[![:space:]]}"}"
        fi

        if [ -z "${!key+x}" ]; then
            export "$key=$val"
        fi
    done < "$env_file"
}

# Print a failure line and exit 1. For a command substitution that may fail,
# which `set -e` would otherwise end with no message:
#   queue=$(api "queue") || fail "Failed to get queue"
fail() {
    echo "❌ $*"
    exit 1
}

# Exit with the given usage line unless the value is a whole number.
require_number() {
    [[ "$1" =~ ^[0-9]+$ ]] || { echo "$2"; exit 1; }
}

# jq function for lists that are cut short: print a line for each of the first
# $LIMIT items of the input array, then say how many were left out.
#   LIMIT=50 api "series" "$JQ_LIMITED"'limited("  \(.title)")'
# shellcheck disable=SC2016,SC2034 # $n is a jq variable; the scripts that source this file use it
JQ_LIMITED='def limited(line): (env.LIMIT | tonumber) as $n
    | (.[:$n][] | line),
      (if length > $n then "  … and \(length - $n) more (not shown)" else empty end);'

url_encode() {
    python3 -c 'import urllib.parse,sys; print(urllib.parse.quote(sys.argv[1]))' "$1"
}

human_bytes() {
    local bytes="$1"
    if command -v numfmt >/dev/null 2>&1; then
        numfmt --to=iec-i --suffix=B "$bytes" 2>/dev/null || echo "${bytes}B"
    else
        echo "${bytes}B"
    fi
}

# Fetch Transmission's X-Transmission-Session-Id response header (portable awk, no grep -oP).
transmission_get_session() {
    local host="${1:-${TRANSMISSION_HOST:-}}"
    local auth="${2:-${TRANSMISSION_AUTH:-}}"
    [ -n "$host" ] && [ -n "$auth" ] || return 0

    curl -s -i --max-time 8 -u "$auth" "http://$host/transmission/rpc" 2>/dev/null \
        | awk '
            tolower($0) ~ /^x-transmission-session-id:[[:space:]]*/ {
                sub(/^[^:]*:[[:space:]]*/, "")
                sub(/\r$/, "")
                print
                exit
            }
        ' || true
}

transmission_rpc() {
    local session="$1"
    local payload="$2"
    local host="${3:-${TRANSMISSION_HOST:-}}"
    local auth="${4:-${TRANSMISSION_AUTH:-}}"

    curl -s --max-time 15 -u "$auth" \
        -H "X-Transmission-Session-Id: $session" \
        -H "Content-Type: application/json" \
        "http://$host/transmission/rpc" \
        -d "$payload" 2>/dev/null
}

arr_api() {
    local base_url="$1"
    local api_key="$2"
    local api_prefix="$3"
    local endpoint="$4"
    local jq_filter="${5:-.}"

    curl -sf --max-time 15 -H "X-Api-Key: ${api_key}" "${base_url}/${api_prefix}/${endpoint}" \
        | jq -r "$jq_filter"
}

jellyfin_api() {
    local endpoint="$1"
    local jq_filter="${2:-.}"

    curl -sf --max-time 15 -H "X-MediaBrowser-Token: ${JELLYFIN_API_KEY}" "${JELLYFIN_URL}/${endpoint}" \
        | jq -r "$jq_filter"
}
