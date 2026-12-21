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

# Cache Homebrew shellenv and refresh automatically when brew is updated.
if [[ -x /opt/homebrew/bin/brew ]]; then
    _brew_cache="${XDG_CACHE_HOME:-$HOME/.cache}/brew/shellenv.zsh"
    if [[ ! -s "$_brew_cache" || /opt/homebrew/bin/brew -nt "$_brew_cache" ]]; then
        mkdir -p "${_brew_cache:h}" 2>/dev/null
        /opt/homebrew/bin/brew shellenv >| "$_brew_cache" 2>/dev/null
    fi
    [[ -s "$_brew_cache" ]] && source "$_brew_cache"
    unset _brew_cache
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

# Completion definitions must be on fpath before compinit.
zinit light zsh-users/zsh-completions
if [[ -d "$HOME/.twilio-cli/autocomplete/functions/zsh" ]]; then
    fpath=("$HOME/.twilio-cli/autocomplete/functions/zsh" $fpath)
fi

# Add in snippets (guard tool-specific snippets so unused tools cost nothing)
zinit snippet OMZL::git.zsh
zinit snippet OMZP::git
zinit snippet OMZP::sudo
(( $+commands[pacman] )) && zinit snippet OMZP::archlinux
(( $+commands[aws] )) && zinit snippet OMZP::aws
(( $+commands[kubectl] )) && zinit snippet OMZP::kubectl
(( $+commands[kubectx] )) && zinit snippet OMZP::kubectx
if [[ -r /opt/homebrew/Library/Taps/homebrew/homebrew-command-not-found/handler.sh || -x /usr/lib/command-not-found || -x /usr/share/command-not-found/command-not-found ]]; then
    zinit snippet OMZP::command-not-found
fi

# Load completions once, reusing the cached dump when it is less than 24h old.
autoload -Uz compinit
zmodload zsh/datetime 2>/dev/null
zmodload -F zsh/stat b:zstat 2>/dev/null
_zcompdump="${ZDOTDIR:-$HOME}/.zcompdump"
typeset -a _zcompdump_mtime
if [[ -f "$_zcompdump" ]] && zstat -A _zcompdump_mtime +mtime "$_zcompdump" 2>/dev/null && (( EPOCHSECONDS - _zcompdump_mtime[1] < 86400 )); then
    compinit -C
else
    # compinit rewrites the dump only when the completions changed, so touch it
    # to start the next 24 hours.
    compinit && touch "$_zcompdump"
fi
unset _zcompdump _zcompdump_mtime

zinit cdreplay -q

# Interactive plugins: fzf-tab must load after compinit and before widget-wrapping
# plugins; zsh-syntax-highlighting must load last.
zinit light Aloxaf/fzf-tab
zinit light zsh-users/zsh-autosuggestions
zinit light zsh-users/zsh-syntax-highlighting

# Source local p10k configuration if it exists
[[ ! -f "${HOME}/bin/.powerlevel10k/powerlevel10k.zsh-theme" ]] || source "${HOME}/bin/.powerlevel10k/powerlevel10k.zsh-theme"
[[ ! -f "${HOME}/bin/.powerlevel10k/config/p10k-robbyrussell.zsh" ]] || source "${HOME}/bin/.powerlevel10k/config/p10k-robbyrussell.zsh"

# Keybindings
bindkey -e
bindkey '^p' history-search-backward
bindkey '^n' history-search-forward
bindkey '^[w' kill-region

# History
# HISTSIZE is what a shell loads and searches, SAVEHIST what the file keeps.
# Keep them equal so everything saved can be searched.
HISTSIZE=10000
HISTFILE=~/.zsh_history
SAVEHIST=$HISTSIZE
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
[[ -d "$HOME/Library/Application Support/Herd/bin" ]] && export PATH="$HOME/Library/Application Support/Herd/bin:$PATH"
[[ -d "$HOME/Library/Application Support/Herd/config/php" ]] && export PHP_INI_SCAN_DIR="$HOME/Library/Application Support/Herd/config/php/:${PHP_INI_SCAN_DIR:-}"

# Added by LM Studio CLI (lms)
[[ -d "$HOME/.cache/lm-studio/bin" ]] && export PATH="$PATH:$HOME/.cache/lm-studio/bin"
# End of LM Studio CLI section

# GNU coreutils first in my terminal. Agent shells drop them, even when
# inherited from the terminal that started the agent, because agents write
# macOS flags such as `stat -f`. NO_GNUBIN comes from the launchers in
# zsh/aliases.sh (no_gnubin). Claude Code builds the PATH for its commands by
# running this file before it sets CLAUDECODE, so CLAUDECODE alone is too late.
if [[ -n $NO_GNUBIN || -n $CLAUDECODE ]]; then
    path=(${path:#/opt/homebrew/opt/coreutils/libexec/gnubin})
elif [[ -d /opt/homebrew/opt/coreutils/libexec/gnubin ]]; then
    export PATH="/opt/homebrew/opt/coreutils/libexec/gnubin:$PATH"
fi

bindkey "^[[A" history-beginning-search-backward
bindkey "^[[B" history-beginning-search-forward

# Put pyenv shims on PATH immediately (0ms) and lazy-load `pyenv` shell integration.
export PYENV_ROOT="$HOME/.pyenv"
[[ -d "$PYENV_ROOT/bin" ]] && export PATH="$PYENV_ROOT/bin:$PATH"
[[ -d "$PYENV_ROOT/shims" ]] && export PATH="$PYENV_ROOT/shims:$PATH"
if (( $+commands[pyenv] )) && ! (( $+functions[pyenv] )); then
    export PYENV_SHELL=zsh
    pyenv() {
        unfunction pyenv
        eval "$(command pyenv init - --no-rehash zsh)"
        pyenv "$@"
    }
fi

# The next line updates PATH for the Google Cloud SDK.
[[ -f "$HOME/Downloads/google-cloud-sdk/path.zsh.inc" ]] && source "$HOME/Downloads/google-cloud-sdk/path.zsh.inc"

# The next line enables shell command completion for gcloud.
[[ -f "$HOME/Downloads/google-cloud-sdk/completion.zsh.inc" ]] && source "$HOME/Downloads/google-cloud-sdk/completion.zsh.inc"

# bun completions
[[ -s "$HOME/.bun/_bun" ]] && source "$HOME/.bun/_bun"

# bun
export BUN_INSTALL="$HOME/.bun"
[[ -d "$BUN_INSTALL/bin" ]] && export PATH="$BUN_INSTALL/bin:$PATH"

# Herd injected PHP configurations.
export HERD_PHP_84_INI_SCAN_DIR="$HOME/Library/Application Support/Herd/config/php/84/"
export HERD_PHP_85_INI_SCAN_DIR="$HOME/Library/Application Support/Herd/config/php/85/"
export HERD_PHP_83_INI_SCAN_DIR="$HOME/Library/Application Support/Herd/config/php/83/"
export HERD_PHP_82_INI_SCAN_DIR="$HOME/Library/Application Support/Herd/config/php/82/"
export HERD_PHP_74_INI_SCAN_DIR="$HOME/Library/Application Support/Herd/config/php/74/"

# Added by Antigravity CLI installer
[[ -d "$HOME/.local/bin" ]] && export PATH="$HOME/.local/bin:$PATH"

# Added by Antigravity IDE
[[ -d "$HOME/.antigravity-ide/antigravity-ide/bin" ]] && export PATH="$HOME/.antigravity-ide/antigravity-ide/bin:$PATH"

# zoxide — initialized LAST so its chpwd/precmd hooks and completions are not
# overridden by plugins or compinit loaded above (satisfies zoxide's doctor check).
(( $+commands[zoxide] )) && eval "$(zoxide init --cmd cd zsh)" 2>/dev/null

# opencode
[[ -d "$HOME/.opencode/bin" ]] && export PATH="$HOME/.opencode/bin:$PATH"

# >>> grok installer >>>
[[ -d "$HOME/.grok/bin" ]] && export PATH="$HOME/.grok/bin:$PATH"
# <<< grok installer <<<

[[ -d "$HOME/.laravel/bin" ]] && export PATH="$HOME/.laravel/bin:$PATH"

[[ -f "$HOME/.config/laravel-cli/env.sh" ]] && . "$HOME/.config/laravel-cli/env.sh"

# Rust (rustup): put ~/.cargo/bin on PATH. rustup also writes this to
# ~/.zshenv, but `reload` only re-sources this file.
if [[ -f "$HOME/.cargo/env" ]]; then
    . "$HOME/.cargo/env"
fi


# Herd injected PHP 8.5 configuration.
export HERD_PHP_85_INI_SCAN_DIR="/Users/mwamodo/Library/Application Support/Herd/config/php/85"


# Herd injected PHP 8.4 configuration.
export HERD_PHP_84_INI_SCAN_DIR="/Users/mwamodo/Library/Application Support/Herd/config/php/84"


# Herd injected PHP 7.4 configuration.
export HERD_PHP_74_INI_SCAN_DIR="/Users/mwamodo/Library/Application Support/Herd/config/php/74"
