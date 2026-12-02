# Deduplicate PATH automatically: many tool installers append to PATH below and
# in zsh/exports.sh, so keep only the first occurrence of each entry.
typeset -U path PATH

# Load environment variables and shell integrations that might produce output
# These need to be BEFORE the instant prompt to avoid warnings

# Safely load environment variables from $HOME/bin/.env
load_env_file() {
    emulate -L zsh
    setopt local_options extendedglob

    local file="${1:-$HOME/bin/.env}"
    [[ -r "$file" ]] || return 0

    local line key val
    while IFS= read -r line || [[ -n "$line" ]]; do
        line="${line%$'\r'}"

        # Skip blank lines and full-line comments
        [[ "$line" =~ '^[[:space:]]*$' ]] && continue
        [[ "$line" =~ '^[[:space:]]*#' ]] && continue

        # Trim leading whitespace and optional export prefix
        line="${line##[[:space:]]#}"
        if [[ "$line" == export[[:space:]]#* ]]; then
            line="${line#export}"
            line="${line##[[:space:]]#}"
        fi

        # Require KEY=VALUE format
        [[ "$line" == *=* ]] || {
            print -u2 "load_env_file: skipped invalid line: $line"
            continue
        }

        key="${line%%=*}"
        val="${line#*=}"

        # Trim whitespace around key and leading whitespace on value
        key="${key##[[:space:]]#}"
        key="${key%%[[:space:]]#}"
        val="${val##[[:space:]]#}"

        # Validate key name
        if [[ ! "$key" =~ '^[A-Za-z_][A-Za-z0-9_]*$' ]]; then
            print -u2 "load_env_file: skipped invalid key: $key"
            continue
        fi

        if [[ "$val" == \"*\" && "$val" == *\" && ${#val} -ge 2 ]]; then
            val="${val:1:${#val}-2}"
        elif [[ "$val" == \'*\' && "$val" == *\' && ${#val} -ge 2 ]]; then
            val="${val:1:${#val}-2}"
        else
            # Strip inline comments for unquoted values when preceded by whitespace
            val="${val%%[[:space:]]\#*}"
            val="${val%%[[:space:]]#}"
        fi

        export "$key=$val"
    done < "$file"
}

load_env_file "$HOME/bin/.env"
unset -f load_env_file

# Load envman (only once, removing duplicate)
if [ -s "$HOME/.config/envman/load.sh" ]; then
    source "$HOME/.config/envman/load.sh"
fi

# Shell integrations that might produce output
eval "$(/opt/homebrew/bin/brew shellenv)" 2>/dev/null

# Cache Twilio completion instead of regenerating it on every shell startup.
# The output only points at ~/.twilio-cli/autocomplete, so it can't go stale.
if (( $+commands[twilio] )); then
    _twilio_cache="${XDG_CACHE_HOME:-$HOME/.cache}/twilio/autocomplete.zsh"
    if [[ ! -s "$_twilio_cache" ]]; then
        mkdir -p "${_twilio_cache:h}" 2>/dev/null
        twilio autocomplete:script zsh >| "$_twilio_cache" 2>/dev/null
    fi
    [[ -s "$_twilio_cache" ]] && source "$_twilio_cache"
    unset _twilio_cache
fi

[[ "$TERM_PROGRAM" == "kiro" ]] && . "$(kiro --locate-shell-integration-path zsh)" 2>/dev/null

# Enable Powerlevel10k instant prompt. Should stay close to the top of ~/.zshrc.
# Initialization code that may require console input (password prompts, [y/n]
# confirmations, etc.) must go above this block; everything else may go below.
# Warp injects its own shell-integration hooks during init that produce output,
# which trips p10k's "console output detected" warning — skip instant prompt there.
if [[ "$TERM_PROGRAM" != "WarpTerminal" ]]; then
    typeset -g POWERLEVEL9K_INSTANT_PROMPT=quiet
    if [[ -r "${XDG_CACHE_HOME:-$HOME/.cache}/p10k-instant-prompt-${(%):-%n}.zsh" ]]; then
        source "${XDG_CACHE_HOME:-$HOME/.cache}/p10k-instant-prompt-${(%):-%n}.zsh"
    fi
fi

# Set the directory we want to store zinit and plugins
ZINIT_HOME="${XDG_DATA_HOME:-${HOME}/.local/share}/zinit/zinit.git"

# Download Zinit, if it's not there yet (moved to avoid console output during init)
if [ ! -d "$ZINIT_HOME" ]; then
    mkdir -p "$(dirname $ZINIT_HOME)" 2>/dev/null
    git clone https://github.com/zdharma-continuum/zinit.git "$ZINIT_HOME" 2>/dev/null
fi

# Source/Load zinit
source "${ZINIT_HOME}/zinit.zsh"

# Add in zsh plugins (removed duplicate Powerlevel10k since we're using instant prompt)
zinit light zsh-users/zsh-syntax-highlighting
zinit light zsh-users/zsh-completions
zinit light zsh-users/zsh-autosuggestions
zinit light Aloxaf/fzf-tab

# Add in snippets
zinit snippet OMZL::git.zsh
zinit snippet OMZP::git
zinit snippet OMZP::sudo
zinit snippet OMZP::archlinux
zinit snippet OMZP::aws
zinit snippet OMZP::kubectl
zinit snippet OMZP::kubectx
zinit snippet OMZP::command-not-found

# Load completions using the cached dump when available for faster startup.
autoload -Uz compinit && compinit -C

zinit cdreplay -q

# Source local p10k configuration if it exists
[[ ! -f "${HOME}/bin/.powerlevel10k/powerlevel10k.zsh-theme" ]] || source "${HOME}/bin/.powerlevel10k/powerlevel10k.zsh-theme"
[[ ! -f "${HOME}/bin/.powerlevel10k/config/p10k-robbyrussell.zsh" ]] || source "${HOME}/bin/.powerlevel10k/config/p10k-robbyrussell.zsh"

# Keybindings
bindkey -e
bindkey '^p' history-search-backward
bindkey '^n' history-search-forward
bindkey '^[w' kill-region

# History
HISTSIZE=5000
HISTFILE=~/.zsh_history
SAVEHIST=10000
HISTORY_IGNORE="(ls|cd|pwd|exit|youtube-dl)"

setopt appendhistory
setopt sharehistory
setopt hist_ignore_space
setopt hist_ignore_all_dups
setopt hist_save_no_dups
setopt hist_find_no_dups

# Completion styling
zstyle ':completion:*' matcher-list 'm:{a-z}={A-Za-z}'
zstyle ':completion:*' list-colors "${(s.:.)LS_COLORS}"
zstyle ':completion:*' menu no
zstyle ':fzf-tab:complete:cd:*' fzf-preview 'ls --color $realpath'
zstyle ':fzf-tab:complete:__zoxide_z:*' fzf-preview 'ls --color $realpath'

# Preferred editor for local and remote sessions
if [[ -n $SSH_CONNECTION ]]; then
    export EDITOR='vim'
else
    export EDITOR='nvim'
fi

[[ -f ${HOME}/bin/zsh/aliases.sh ]] && source ${HOME}/bin/zsh/aliases.sh
[[ -f ${HOME}/bin/zsh/exports.sh ]] && source ${HOME}/bin/zsh/exports.sh

# Herd injected PHP binary.
export PATH="$HOME/Library/Application Support/Herd/bin/":$PATH
export PHP_INI_SCAN_DIR="$HOME/Library/Application Support/Herd/config/php/":$PHP_INI_SCAN_DIR

# Added by LM Studio CLI (lms)
export PATH="$PATH:$HOME/.cache/lm-studio/bin"
# End of LM Studio CLI section

# GNU coreutils first in my terminal. Agent shells (Claude Code sets
# CLAUDECODE) drop them, even when inherited from the terminal that started
# the agent, because agents write macOS flags such as `stat -f`.
if [[ -n $CLAUDECODE ]]; then
    path=(${path:#/opt/homebrew/opt/coreutils/libexec/gnubin})
else
    export PATH="/opt/homebrew/opt/coreutils/libexec/gnubin:$PATH"
fi

bindkey "^[[A" history-beginning-search-backward
bindkey "^[[B" history-beginning-search-forward

export PYENV_ROOT="$HOME/.pyenv"
[[ -d $PYENV_ROOT/bin ]] && export PATH="$PYENV_ROOT/bin:$PATH"
eval "$(pyenv init - zsh)"

# The next line updates PATH for the Google Cloud SDK.
if [ -f '/Users/mwamodo/Downloads/google-cloud-sdk/path.zsh.inc' ]; then . '/Users/mwamodo/Downloads/google-cloud-sdk/path.zsh.inc'; fi

# The next line enables shell command completion for gcloud.
if [ -f '/Users/mwamodo/Downloads/google-cloud-sdk/completion.zsh.inc' ]; then . '/Users/mwamodo/Downloads/google-cloud-sdk/completion.zsh.inc'; fi

# bun completions
[ -s "/Users/mwamodo/.bun/_bun" ] && source "/Users/mwamodo/.bun/_bun"

# bun
export BUN_INSTALL="$HOME/.bun"
export PATH="$BUN_INSTALL/bin:$PATH"

# Herd injected PHP 8.4 configuration.
export HERD_PHP_84_INI_SCAN_DIR="/Users/mwamodo/Library/Application Support/Herd/config/php/84/"

# Herd injected PHP 8.5 configuration.
export HERD_PHP_85_INI_SCAN_DIR="/Users/mwamodo/Library/Application Support/Herd/config/php/85/"

# Herd injected PHP 8.3 configuration.
export HERD_PHP_83_INI_SCAN_DIR="/Users/mwamodo/Library/Application Support/Herd/config/php/83/"

# Herd injected PHP 8.2 configuration.
export HERD_PHP_82_INI_SCAN_DIR="/Users/mwamodo/Library/Application Support/Herd/config/php/82/"

# Herd injected PHP 7.4 configuration.
export HERD_PHP_74_INI_SCAN_DIR="/Users/mwamodo/Library/Application Support/Herd/config/php/74/"


# Added by Antigravity CLI installer
export PATH="/Users/mwamodo/.local/bin:$PATH"


# Added by Antigravity IDE
export PATH="/Users/mwamodo/.antigravity-ide/antigravity-ide/bin:$PATH"

# zoxide — initialized LAST so its chpwd/precmd hooks and completions are not
# overridden by plugins or compinit loaded above (satisfies zoxide's doctor check).
eval "$(zoxide init --cmd cd zsh)" 2>/dev/null

# opencode
export PATH=/Users/mwamodo/.opencode/bin:$PATH

# >>> grok installer >>>
export PATH="$HOME/.grok/bin:$PATH"
# <<< grok installer <<<

export PATH="$HOME/.laravel/bin:$PATH"

. "$HOME/.config/laravel-cli/env.sh"

# Rust (rustup): put ~/.cargo/bin on PATH. rustup also writes this to
# ~/.zshenv, but `reload` only re-sources this file.
if [[ -f "$HOME/.cargo/env" ]]; then
    . "$HOME/.cargo/env"
fi
