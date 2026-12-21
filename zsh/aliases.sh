# shellcheck shell=bash
# programs & software aliases
alias vim="nvim"
alias vi="nvim"
alias v="vi"

# laravel & dev work

alias composer="herd composer"

alias artisan="php artisan"
alias art="artisan"
alias a="artisan"

alias horizon="a horizon"
alias a:h="horizon"

alias a:cc="a cache:clear"
alias a:op="a optimize:clear"

alias log:clear="truncate -s 0 storage/logs/laravel*.log"

alias a:t="a test"
alias a:tp="a test --parallel"
alias a:tc="herd coverage ./vendor/bin/pest --coverage --coverage-html=public/test-coverage"
alias a:ts="a test --stop-on-failure"
alias commit:ai="pi --no-session --print --model xai/grok-4.7 'commit all changes'"
alias commit:ai:push="pi --no-session --print --model xai/grok-4.7 'commit and push all changes'"
alias wip="commit:push"

alias n="npm"
alias nr="n run"

alias npm:build="nr build"
alias npm:dev="nr dev"

alias n:b="npm:build"
alias n:d="npm:dev"

alias queue:work="a queue:work"
alias queue:listen="a queue:listen"

alias q:w="queue:work"
alias q:l="queue:listen"

alias migrate="a migrate"
alias ms="a migrate:status"
alias mff="a migrate:fresh && a optimize:clear"

alias mfs="a migrate:fresh --seed && a optimize:clear"
alias mfsr="a migrate:fresh --seed && a optimize:clear && redis-cli flushdb"

alias tinker="a tinker"

alias db:wipe="a db:wipe"
alias db:seed="a db:seed"

alias s:r="schedule:run"

alias expose="expose --server-host=repounlock.com --no-vite-detection"
alias share="herd share --server-host=repounlock.com --no-vite-detection"
alias h:s="share"

alias flux:icon="artisan flux:icon"

# system
alias history="fc -l 1"
alias reload="source ~/.zshrc"

# python
alias python="python3"
alias pip="pip3"

# ls & lsd
alias l="lsd"
alias ls="lsd"
alias la="l -A"
alias ll="l -Fl"
alias lla="l -FlA"

# git
alias g="git"

alias ga="g add"
alias gaa="g add ."

alias gst="g status"
alias gc="g commit -S"
alias gcm="g commit -S -m"

alias gp="g push"
alias gpl="g pull"

alias push="gp"
alias push:main="gp origin main"

alias gb="g branch"
alias gbd="g branch -d"
alias gco="g checkout"

alias gd="g diff"

alias gl="g log"
alias gll="g log --oneline --decorate --all --graph"

alias gt="g tag -S"

# mysql herd
alias mysql="mysql -u root -h 127.0.0.1 -P 3306 -p"

# terminal tools
alias cat="bat"
alias top="bpytop"
alias htop="bpytop"
alias tmux="tmux -u"
alias neofetch="fastfetch"

# youtube-dl
alias youtube-dl-mp4="youtube-dl -f 'bestvideo[ext=mp4]+bestaudio[ext=m4a]/best[ext=mp4]/best'"

# tailscale
alias tailscale="/Applications/Tailscale.app/Contents/MacOS/Tailscale"

# ai stuff
# Start an agent without GNU coreutils on PATH: agents write macOS flags such
# as `stat -f`. NO_GNUBIN tells .zshrc not to add them back in the shells the
# agent opens.
no_gnubin() {
    local trimmed=":$PATH:"
    trimmed="${trimmed//:\/opt\/homebrew\/opt\/coreutils\/libexec\/gnubin:/:}"
    trimmed="${trimmed#:}"
    NO_GNUBIN=1 PATH="${trimmed%:}" "$@"
}
# Complete the wrapped command, as for `sudo` or `nohup`
command -v compdef > /dev/null && compdef _precommand no_gnubin

alias claude="no_gnubin claude --dangerously-skip-permissions"
alias opus="claude --model opus"
alias fable="claude --model fable"
alias sonnet="claude --model sonnet"
alias agy="no_gnubin agy --dangerously-skip-permissions"
alias grok="no_gnubin grok"
alias pi="no_gnubin pi"

# Codex
alias codex="no_gnubin codex"
alias cx="codex --approve-for-me"
alias astra="cx -m gpt-6.3-astra"
alias sol="cx -m gpt-6.2-sol"
alias terra="cx -m gpt-6.1-terra"
alias luna="cx -m gpt-6-luna"

alias cxr="cx resume --last"
alias cxs="cx resume"
alias cxf="cx fork --last"
alias cxa="cx agents"
alias cxw="cx --worktree"
alias cxp="codex exec"
alias cxreview="codex review"

# Disables both approvals and sandboxing
alias cxy="codex --dangerously-bypass-approvals-and-sandbox"
