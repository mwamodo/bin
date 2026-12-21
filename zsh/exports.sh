# shellcheck shell=bash
# npm global path to prevent install npm with sudo
NPM_PACKAGES="${HOME}/.npm-packages"

# Prepend existing tool bin directories to PATH
[ -d "$HOME/.local/bin" ] && export PATH="$HOME/.local/bin:$PATH"
[ -d "$NPM_PACKAGES/bin" ] && export PATH="$NPM_PACKAGES/bin:$PATH"
[ -d "/usr/local/mysql/bin" ] && export PATH="/usr/local/mysql/bin:$PATH"

# redis path for DBngin
[ -d "/Users/Shared/DBngin/redis/7.0.0/bin" ] && export PATH="/Users/Shared/DBngin/redis/7.0.0/bin:$PATH"

# mysql path for DBngin
[ -d "/Users/Shared/DBngin/mysql/8.0.33/bin" ] && export PATH="/Users/Shared/DBngin/mysql/8.0.33/bin:$PATH"

[ -d "$HOME/bin/scripts" ] && export PATH="$HOME/bin/scripts:$PATH"

[ -d "$HOME/.composer/vendor/bin" ] && export PATH="$HOME/.composer/vendor/bin:$PATH"

[ -d "$HOME/Applications/WezTerm.app/Contents/MacOS" ] && export PATH="$HOME/Applications/WezTerm.app/Contents/MacOS:$PATH"

[ -d "$HOME/develop/flutter/bin" ] && export PATH="$HOME/develop/flutter/bin:$PATH"

# Leading colon lets `man` inherit system default manpaths without spawning `manpath`.
[ -d "$NPM_PACKAGES/share/man" ] && export MANPATH="${MANPATH-}:$NPM_PACKAGES/share/man"

# GBPN: scripts/deploy.sh stops unless `make signoff` passed on the commit
export GBPN_REQUIRE_SIGNOFF=1

# Lazy-load nvm: put the default Node version on PATH immediately (~0ms) and
# only source nvm.sh on explicit `nvm` calls or when entering a project with .nvmrc.
NVM_DIR="$([ -z "${XDG_CONFIG_HOME-}" ] && printf %s "${HOME}/.nvm" || printf %s "${XDG_CONFIG_HOME}/nvm")"
export NVM_DIR

_nvm_add_default_to_path() {
    [ -d "$NVM_DIR/versions/node" ] || return 0
    [ -n "${ZSH_VERSION-}" ] && setopt local_options null_glob numeric_glob_sort

    local alias_name="default" target="" candidate="" dir=""
    local depth=0
    while [ "$depth" -lt 5 ]; do
        if [ -f "$NVM_DIR/alias/$alias_name" ]; then
            IFS= read -r target < "$NVM_DIR/alias/$alias_name"
            target="${target//$'\r'/}"
            if [ "$target" = "lts/*" ] && [ -d "$NVM_DIR/alias/lts" ]; then
                local lts_file=""
                for lts_file in "$NVM_DIR/alias/lts"/*; do
                    [ -f "$lts_file" ] && alias_name="lts/${lts_file##*/}"
                done
            elif [ -f "$NVM_DIR/alias/$target" ]; then
                alias_name="$target"
            else
                alias_name="$target"
                break
            fi
        else
            break
        fi
        depth=$((depth + 1))
    done

    case "$alias_name" in
        ""|default|system|iojs*) ;;
        node)
            for dir in "$NVM_DIR/versions/node"/v*/bin; do
                [ -d "$dir" ] && candidate="$dir"
            done
            ;;
        *)
            local ver="${alias_name#v}"
            if [ -d "$NVM_DIR/versions/node/v${ver}/bin" ]; then
                candidate="$NVM_DIR/versions/node/v${ver}/bin"
            else
                for dir in "$NVM_DIR/versions/node/v${ver}"*/bin; do
                    [ -d "$dir" ] && candidate="$dir"
                done
            fi
            ;;
    esac

    [ -n "$candidate" ] && export PATH="$candidate:$PATH"
}

if [ -s "$NVM_DIR/nvm.sh" ] && ! command -v nvm >/dev/null 2>&1; then
    _nvm_add_default_to_path
    unset -f _nvm_add_default_to_path

    _nvm_load() {
        unset -f nvm _nvm_load 2>/dev/null || true
        # shellcheck source=/dev/null
        \. "$NVM_DIR/nvm.sh" --no-use
    }

    nvm() {
        _nvm_load
        nvm "$@"
    }
else
    unset -f _nvm_add_default_to_path
fi

nvm_find_project_nvmrc() {
    local dir="$PWD"
    while [[ "$dir" != "/" ]]; do
        [[ -f "$dir/.nvmrc" ]] && {
            print -r -- "$dir/.nvmrc"
            return 0
        }
        dir="${dir:h}"
    done
    return 1
}

# set SSH_AUTH_SOCK for 1password
export SSH_AUTH_SOCK=~/Library/Group\ Containers/2BUA8C4S2C.com.1password/t/agent.sock

# Load the project Node version only when a .nvmrc exists.
autoload -U add-zsh-hook
load-nvmrc() {
    local nvmrc_path node_version nvmrc_node_version

    nvmrc_path="$(nvm_find_project_nvmrc)" || return 0

    type _nvm_load >/dev/null 2>&1 && _nvm_load
    command -v nvm >/dev/null 2>&1 || return 0

    node_version="$(nvm version)"
    nvmrc_node_version="$(nvm version "$(<"$nvmrc_path")")"

    if [[ "$nvmrc_node_version" == "N/A" ]]; then
        nvm install
    elif [[ "$nvmrc_node_version" != "$node_version" ]]; then
        nvm use >/dev/null
    fi
}

add-zsh-hook chpwd load-nvmrc
[[ -n "$(nvm_find_project_nvmrc)" ]] && load-nvmrc

# misc.
if GPG_TTY=$(tty 2>/dev/null); then
    export GPG_TTY
else
    unset GPG_TTY
fi
# fzf's option save/restore tries to reset the read-only `zle` option in
# interactive shells, printing a harmless "can't change option: zle" twice.
# Drop that cosmetic stderr noise; fzf itself still loads fine.
# shellcheck source=/dev/null
source <(fzf --zsh) 2>/dev/null

# functions
hist() {
    history | awk '{print $2}' | sort | uniq -c | sort -rn | head -10
}

# The message is every argument joined, so `commit fix the thing` needs no quotes.
commit () {
    local message="${*:-WIP}"

    git add . && git commit -S -a -m "$message"
}

# Stops before the push when the commit fails. With nothing to commit, pushes
# what is already committed.
commit:push () {
    local message="${*:-WIP}"
    local branch

    branch=$(git branch --show-current) || return
    if [ -z "$branch" ]; then
        echo "commit:push: not on a branch" >&2
        return 1
    fi

    git add . || return
    if ! git diff --cached --quiet || ! git diff --quiet; then
        git commit -S -a -m "$message" || return
    fi
    git push origin "$branch"
}

switch:master () {
    git checkout master
    git pull origin master
}

schedule:run () {
    while true; do
        echo "Running Laravel schedule at $(date)"
        php artisan schedule:run >> storage/logs/scheduler.log 2>&1
        sleep 60
    done
}

lab() {
    if [ $# -eq 0 ]; then
        ssh rick@"${HOME_IP}"
    else
        ssh -tt rick@"${HOME_IP}" "bash -ic '$*'"
    fi
}

lab:suspend() {
    ssh -t rick@"${HOME_IP}" 'sudo systemctl suspend'
}

lab:sleep() {
    local day
    day=$(date +%u)
    local waketime="16:30"

    [[ "$day" -eq 6 || "$day" -eq 7 ]] && waketime="10:00"

    local current_time
    current_time=$(date +%H%M)
    local wake_time_cmp="${waketime//:/}"
    local target_day="today"

    if [[ "$current_time" > "$wake_time_cmp" ]]; then
        target_day="tomorrow"
        # calculate wake time for tomorrow
        # if today is Friday (5) or Saturday (6), tomorrow is weekend (Sat/Sun)
        if [[ "$day" -eq 5 || "$day" -eq 6 ]]; then
            waketime="10:00"
        else
            waketime="16:30"
        fi
    fi

    echo "Manually suspending. Server will wake at $waketime $target_day."
    ssh -t rick@"${HOME_IP}" "sudo rtcwake -m mem -t \$(date -d '$target_day $waketime' +%s)"
}

lab:wake() {
    wakeonlan "${HOME_MAC}"
}

# Open this project's priorities doc in leaf. PRIORITIES_DOC in ~/bin/.env is the
# doc's path with {project} where the project's name goes. The project is the git
# repo's folder name in lowercase, and a worktree counts as its main repo; outside
# a repo it's the current folder's name.
priorities() {
    if [[ -z "${PRIORITIES_DOC-}" ]]; then
        print -u2 "priorities: set PRIORITIES_DOC in ~/bin/.env"
        return 1
    fi

    local common project doc
    if common=$(git rev-parse --path-format=absolute --git-common-dir 2>/dev/null); then
        project=${common:h:t}
    else
        project=${PWD:t}
    fi
    project=${project:l}

    doc=${PRIORITIES_DOC//\{project\}/$project}
    doc=${doc/#\~/$HOME}

    if [[ ! -f "$doc" ]]; then
        print "no priorities doc"
        return 1
    fi

    leaf "$doc"
}

# Set terminal window/tab title to current directory
set_name() {
    print -Pn "\e]1;%2~\a"
}

if [ -n "$ZSH_VERSION" ]; then
    precmd_functions+=(set_name)
elif [ -n "$BASH_VERSION" ]; then
    PROMPT_COMMAND='set_name'
fi
