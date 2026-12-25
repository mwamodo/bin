# Dotfiles

Configs, customizations, and themes to personalize my macOS experience, with a heavy focus on **Laravel (Herd)** development and modern CLI tools.

> [!IMPORTANT]
> Feel free to look around, contribute and suggest improvements. However, these will remain my personal config files/preferences written to selfishly fit my needs.

## Features

- **Shell**: **Zsh** optimized with [`zinit`](https://github.com/zdharma-continuum/zinit), lazy-loaded `nvm`/`pyenv`, cached `brew shellenv`, and **Powerlevel10k** instant prompt.
- **Terminals & Multiplexers**: **Ghostty** (Catppuccin), **WezTerm** (Palenight in dark mode, Flexoki in light mode), **Rex** (custom actions, floating tools, project picker, Leaf integration), and **Tmux** with TPM and the `t` session helper.
- **Navigation**: **zoxide** (`cd`) for smarter directory jumping.
- **Editor**: **Neovim** (kickstart-based, `lazy.nvim`, Catppuccin adaptive theme) — aliased to `vim` and `vi`.
- **Laravel Integration**: deep integration with **Herd**, **Artisan**, **Composer**, and **NPM**, including extensive aliases and helper functions.
- **Modern CLI Tools**: Replaces standard tools with better alternatives:
  - `ls` → `lsd` (icons, colors)
  - `cat` → `bat` (syntax highlighting)
  - `top` → `bpytop` (beautiful resource monitoring)
  - `neofetch` → `fastfetch` (system info)
- **AI Agents & Skills**: Shared global instructions (`agents/`) and skills synced across Claude Code, Codex, Antigravity, and `~/.agents/skills` via `scripts/sync-skills`.
- **Home Lab Helpers**: SSH shortcuts, Wake-on-LAN, and Jellyfin / Sonarr / Radarr / Prowlarr / Transmission scripts (`scripts/`).

## Prerequisites

Ensure you have the following installed before running the setup:

1. **git**
2. **zsh**
3. **tmux**
4. **neovim**
5. **fzf** (Required for the `t` script and shell integrations)
6. **tree-sitter-cli** 0.26.1 or later, from a package manager rather than npm (Required to build Neovim's Treesitter parsers)
7. **A C compiler** (Required to build Neovim's Treesitter parsers)
8. **Recommended / Optional Tools**:
   - `lsd`, `bat`, `zoxide`, `fastfetch`, `bpytop`
   - `lazygit`, `rex`, `leaf` (for Rex floats & reader integration)
   - `icalBuddy` (macOS, for tmux's calendar status widget)

## Installation

1. Set `zsh` as your default shell.
2. Clone the repository to your home directory:
   ```bash
   git clone https://github.com/mwamodo/bin.git $HOME/bin
   ```
3. Run the installation script:

   ```bash
   cd $HOME/bin
   chmod +x install
   ./install
   ```

### What the install script does

The `install` script links configuration files from this repo into your home directory (`~/.zshrc`, `~/.tmux.conf`, `~/.config/nvim`, `~/.config/stylua/stylua.toml`, `~/.config/wezterm`, `~/.config/ghostty`, `~/.config/rex/{user.lua,actions.lua,list-projects.sh}`, `~/.gitignore` from `.gitignore_global`, and global agent instructions for Claude Code, Codex, and Antigravity), runs `scripts/sync-skills`, and clones **TPM** and **Powerlevel10k** automatically if missing.

- **Dry run**: `./install -n` (See what happens without making changes or creating directories)
- **Verbose**: `./install -v` (Detailed output, forwarded to `sync-skills`)
- **Safe**: Backs up existing configurations before linking (never deletes them).

To keep agent skills synced automatically in the background, run `./scripts/sync-skills --install` (sets up a LaunchAgent on macOS or a systemd user service on Linux).

## Directory Structure

| Path | Description |
| :--- | :--- |
| **`zsh/`** | Shell aliases (`aliases.sh`) and environment exports/integrations (`exports.sh`). |
| **`tmux/`** | Tmux configuration (`tmux.conf`, `tmux.reset.conf`) and calendar status script (`scripts/cal.sh`). |
| **`rex/`** | Rex configuration (`user.lua` key bindings, `actions.lua` custom actions) and `list-projects.sh`, linked into `~/.config/rex` while keeping `~/.config/rex/init.lua` local for `leaf rex install`. |
| **`nvim/`** | Complete Neovim configuration based on kickstart.nvim. |
| **`wezterm/`** | WezTerm terminal configuration (Monaspace Krypton font, Palenight dark and Flexoki light themes). |
| **`ghostty/`** | Ghostty terminal configuration (Monaspace Krypton font, Catppuccin adaptive theme), linked to `~/.config/ghostty`. |
| **`agents/`** | Global agent instructions (`global-CLAUDE.md`, `lab-CLAUDE.md`) and skills synced by `scripts/sync-skills`. |
| **`scripts/`** | Custom scripts (`t`, `sync-skills`, `test-against-head`, `transmission`, lab/media helpers) and shared shell helpers (`scripts/lib/common.sh`). |
| **`.zshrc`** | Main shell configuration file (zinit plugins, keybindings, history, completions). |
| **`.gitignore_global`** | Minimal global git excludes file linked to `~/.gitignore`. |

## Usage & Configuration

### Environment Variables

Create a `.env` file in `~/bin/` to store local Mac secrets and machine-specific configs. This file is ignored by git and safely loaded on shell startup.

```bash
# Example ~/bin/.env
HOME_IP=192.168.1.5
HOME_MAC=aa:bb:cc:dd:ee:ff
HOME_TRANSMISSION_PORT=9091
HOME_TRANSMISSION_USERNAME=admin
HOME_TRANSMISSION_PASSWORD=secret
PRIORITIES_DOC=~/notes/work/{project}/priorities.md
TMUX_CAL_EXCLUDE=training,you@example.com
```

Lab media scripts read secrets from `~/bin/scripts/.env` instead (see [`scripts/.env.example`](scripts/.env.example)).

### Node Version Management

The shell automatically detects `.nvmrc` files and switches Node versions via **nvm** when changing directories.

### Top Aliases

#### Laravel & PHP

| Alias | Command | Description |
| :--- | :--- | :--- |
| `a` | `php artisan` | Run artisan commands |
| `migrate` | `a migrate` | Run migrations |
| `mfs` | `a migrate:fresh --seed && a optimize:clear` | Fresh migration with seeds |
| `mfsr` | `mfs && redis-cli flushdb` | Fresh migration, seed, and flush Redis |
| `tinker` | `a tinker` | Enter execution loop |
| `a:t` | `a test` | Run tests |
| `a:tp` | `a:t --parallel` | Run tests in parallel |
| `a:tc` | `herd coverage ./vendor/bin/pest --coverage --coverage-html=public/test-coverage` | Run tests with HTML coverage report |
| `a:cc` | `a cache:clear` | Clear caches |
| `a:op` | `a optimize:clear` | Clear optimized files |
| `expose` | `expose --server-host=repounlock.com --no-vite-detection` | Expose local site |
| `share` / `h:s` | `herd share --server-host=repounlock.com --no-vite-detection` | Share via Herd |

#### Git

| Alias | Command | Description |
| :--- | :--- | :--- |
| `g` | `git` | Git shorthand |
| `gst` | `git status` | Status |
| `ga` | `git add` | Stage files |
| `gaa` | `git add .` | Stage all |
| `gc` | `git commit -S` | Signed commit |
| `gcm` | `git commit -S -m` | Signed commit with message |
| `gp` | `git push` | Push |
| `gco` | `git checkout` | Checkout branch |
| `gd` | `git diff` | Diff |
| `gl` / `gll` | `git log` / `git log --oneline --decorate --all --graph` | Log |

#### System & Tools

| Alias | Command | Description |
| :--- | :--- | :--- |
| `l` / `ls` | `lsd` | List files with icons |
| `la` | `lsd -A` | List all files |
| `ll` | `lsd -Fl` | List with details |
| `cat` | `bat` | View file with syntax highlighting |
| `top` | `bpytop` | System resource monitor |
| `neofetch` | `fastfetch` | System info |
| `tmux` | `tmux -u` | Start Tmux |
| `vim` / `vi` / `v` | `nvim` | Open Neovim |

### Helper Functions

| Function | Description |
| :--- | :--- |
| `commit [message]` | Stage all and commit (`WIP` if no message) |
| `commit:push [message]` / `wip` | Stage, commit, and push to current branch |
| `switch:master` | Checkout master and pull |
| `schedule:run` | Loop `php artisan schedule:run` every 60 seconds |
| `lab [command]` | SSH into home server, or run a remote command |
| `lab:suspend` | Suspend home server |
| `lab:sleep` | Suspend home server with RTC wake time |
| `lab:wake` | Wake home server via Wake-on-LAN |
| `priorities` | Open the project's priorities doc (`PRIORITIES_DOC` in `.env`) in leaf |

### Tmux Smart Session Manager (`t`)

The `t` script (on `PATH` via `scripts/`) manages tmux project sessions using the same project list as Rex (`rex/list-projects.sh`).

- **`t`**: Opens `fzf` to pick a project.
- **`t [directory]`**: Directly opens or attaches to a tmux session for that directory (resolves relative paths like `t .`).

It automatically names sessions based on the resolved folder name and handles attaching/detaching seamlessly.

### Rex (`rex/`)

The Rex counterpart to `t` plus tmux-style bindings in `rex/user.lua` and custom actions in `rex/actions.lua`:

- **Open Project (`Ctrl-a` + `s`)**: Lists projects from `rex/list-projects.sh` — each git repo directly in `~/develop`, folders inside nested containers (`worktrees/`, `cipherwill/`), projects grouped by language in `~/develop/laravel/*/*` (`php/`, `go/`, `rust/`) and `~/develop/packages/*/*`, and `~/bin` (skipping `flutter/` and `templates/`). Sessions are labelled by folder name (or `parent/name` on collision). Also runnable from the CLI via `rex do open_project dir="$HOME/bin"`.
- **Floating tools**: `Ctrl-a g` (Lazygit), `Ctrl-a e` (Neovim), `Ctrl-a Shift-n` (Notes vault).
- **Repeat & resize**: `Ctrl-a Ctrl-r` enters repeat mode (`Enter`/`Esc` exits); resize panes with `,` / `.` / `=` / `Shift--`.
- **Local `init.lua`**: `~/.config/rex` stays a real directory so `leaf rex install` can manage its local plugin block in `~/.config/rex/init.lua` without dirtying git.

### Tmux Plugins & Features

Plugins are managed via [TPM](https://github.com/tmux-plugins/tpm) in `~/.tmux/plugins/tpm`. Key features include:

- **Catppuccin theme** with status modules: session, directory, meetings (calendar, polled every 30s), and date/time.
- **`tmux-sessionx`** (`Ctrl-a` + `s`): Fuzzy session switcher with zoxide integration.
- **`tmux-floax`** (`Ctrl-a` + `p`): Floating popup window for quick tasks.
- **`tmux-fzf-url`**: Open URLs from the buffer with `fzf`.
- **`tmux-thumbs`** (`Ctrl-a` + `Space`): Rapid copy-paste of file paths, IPs, etc.
- **Pane navigation & control**: `Ctrl-h/j/k/l` moves between tmux panes or Neovim splits; `Ctrl-a` + `,` / `.` / `=` / `_` resizes panes; `Ctrl-a a` sends a literal `Ctrl-a`.

### Transmission Remote Controller (`transmission`)

A Python CLI script to manage a remote Transmission daemon.

```bash
transmission --list              # List all torrents
transmission --downloading       # List active downloads
transmission --pause-all         # Pause everything
transmission --start-all         # Resume everything
transmission --stop 1 2 3        # Stop specific torrent IDs
```
