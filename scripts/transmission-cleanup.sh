#!/bin/bash
# shellcheck disable=SC1091
# Remove all completed torrents (keeps the downloaded files)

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

# Get completed torrents (100% done)
COMPLETED=$(transmission_rpc "$SESSION" '{"method":"torrent-get","arguments":{"fields":["id","name","percentDone"]}}' | \
    jq -r '.arguments.torrents[] | select(.percentDone == 1) | "\(.id)|\(.name)"')

if [ -z "$COMPLETED" ]; then
    echo "✅ No completed torrents to remove"
    exit 0
fi

# Remove each completed torrent (keep files)
echo "🗑️  Removing completed torrents..."
failed=0
while IFS='|' read -r id name; do
    RESPONSE=$(transmission_rpc "$SESSION" "{\"method\":\"torrent-remove\",\"arguments\":{\"ids\":[$id],\"delete-local-data\":false}}")

    if echo "$RESPONSE" | jq -e 'select(.result == "success")' > /dev/null 2>&1; then
        echo "   ✅ Removed [$id] $name"
    else
        echo "   ❌ Failed to remove [$id] $name"
        failed=$((failed + 1))
    fi
done <<< "$COMPLETED"

if [ "$failed" -gt 0 ]; then
    echo "⚠️  Cleanup finished with $failed failed removal(s)"
    exit 1
fi

echo "✅ Cleanup complete"
