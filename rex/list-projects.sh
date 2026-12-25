#!/bin/bash
# Print the folder of every project, sorted. The "Open Project" action in actions.lua
# (ctrl+a s) lists them in its picker.
#
# Projects are each git repo directly in ~/develop, the folders inside every other
# folder in ~/develop (worktrees, cipherwill, ...), and ~/bin. ~/develop/laravel and
# ~/develop/packages group theirs by language, so their projects are one level deeper.
# ~/develop/flutter and ~/develop/templates are skipped.
set -eu

# Print each argument that is a folder, without its trailing slash. An unmatched
# glob arrives as the pattern itself and is dropped.
folders() {
    local path
    for path in "$@"; do
        if [ -d "$path" ]; then echo "${path%/}"; fi
    done
}

projects() {
    local dir
    for dir in "$HOME"/develop/*/; do
        dir=${dir%/}
        case ${dir##*/} in
        # Skip folders that hold no projects. flutter is the Flutter SDK checkout.
        flutter | templates) ;;
        # Grouped by language: laravel/php/<name>, laravel/go/<name>, packages/js/<name>.
        laravel | packages) folders "$dir"/*/*/ ;;
        *)
            if [ -e "$dir/.git" ]; then
                echo "$dir"
            else
                folders "$dir"/*/
            fi
            ;;
        esac
    done
    [ -d "$HOME/bin" ] && echo "$HOME/bin"
}

projects | sort
