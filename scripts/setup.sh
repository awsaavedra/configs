#!/usr/bin/env bash
#
# setup.sh — First-run bootstrap for a fresh Linux/WSL2 dev environment.
# Supports Debian/Ubuntu (apt) and Arch/Omarchy (pacman).
# Idempotent: safe to re-run. Uses a stamp file to skip on subsequent logins.
#
set -euo pipefail

STAMP="$HOME/.setup-complete"
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO_DIR="$(cd "$SCRIPT_DIR/.." && pwd)"

if [ -f "$STAMP" ]; then
    echo "Setup already completed. To re-run, delete $STAMP"
    exit 0
fi

echo "============================================"
echo " First-run environment setup"
echo "============================================"

# --------------------------------------------------
# 1. System packages
# --------------------------------------------------
if command -v pacman &>/dev/null; then
    # Arch / Omarchy. No -Syu here: Omarchy upgrades go through omarchy-update.
    echo "[1/8] Installing system packages (pacman)..."
    sudo pacman -S --needed --noconfirm \
        base-devel curl wget git vim tmux fzf ripgrep fd bat htop tree jq \
        docker bash-completion python python-pip zip unzip hugo maven gradle \
        ca-certificates gnupg \
        || { echo "  pacman failed — run 'omarchy-update' (or 'sudo pacman -Syu') and re-run."; exit 1; }
elif command -v apt &>/dev/null; then
    echo "[1/8] Updating apt and installing system packages..."
    sudo apt update && sudo apt upgrade -y
    sudo apt install -y \
        build-essential curl wget git vim tmux fzf ripgrep fd-find bat htop \
        tree jq docker.io bash-completion python3 python3-pip python3-venv \
        zip unzip hugo maven gradle software-properties-common \
        apt-transport-https ca-certificates gnupg lsb-release
else
    echo "[1/8] No pacman or apt found — skipping system packages."
fi

# --------------------------------------------------
# 2. Symlinks for Debian/Ubuntu naming quirks
# --------------------------------------------------
echo "[2/8] Creating symlinks for bat and fd..."
mkdir -p "$HOME/.local/bin"

if command -v batcat &>/dev/null && ! command -v bat &>/dev/null; then
    ln -sf "$(which batcat)" "$HOME/.local/bin/bat"
fi

if command -v fdfind &>/dev/null && ! command -v fd &>/dev/null; then
    ln -sf "$(which fdfind)" "$HOME/.local/bin/fd"
fi

# --------------------------------------------------
# 3. Docker — add current user to docker group
# --------------------------------------------------
echo "[3/8] Configuring Docker..."
if ! grep -qw docker <<< "$(groups "$USER")"; then
    sudo usermod -aG docker "$USER"
    echo "  Added $USER to docker group (log out and back in to take effect)."
fi

# --------------------------------------------------
# 4. SDKMAN + Java + Kotlin
# --------------------------------------------------
echo "[4/8] Installing SDKMAN, Java 17, and Kotlin..."
if [ ! -d "$HOME/.sdkman" ]; then
    curl -s "https://get.sdkman.io" | bash
fi

# Source SDKMAN in this script so we can use sdk commands (its scripts trip nounset)
set +u
export SDKMAN_DIR="$HOME/.sdkman"
# shellcheck source=/dev/null
[[ -s "$SDKMAN_DIR/bin/sdkman-init.sh" ]] && source "$SDKMAN_DIR/bin/sdkman-init.sh"

if ! grep -q "17" <<< "$(sdk current java 2>/dev/null)"; then
    sdk install java 17.0.13-tem || sdk install java 17.0.12-tem || sdk install java || true
fi

if ! command -v kotlin &>/dev/null; then
    sdk install kotlin || true
fi
set -u

# --------------------------------------------------
# 5. Python packages
# --------------------------------------------------
echo "[5/8] Installing Python packages..."
if [ -f "$SCRIPT_DIR/requirements.txt" ]; then
    # Arch/newer Debian mark system Python externally-managed (PEP 668); a --user
    # install only touches ~/.local, so allow it. Non-fatal: dotfiles still deploy.
    PIP_BREAK_SYSTEM_PACKAGES=1 python3 -m pip install --user -r "$SCRIPT_DIR/requirements.txt" \
        || echo "  WARNING: pip install failed — continuing."
else
    echo "  WARNING: requirements.txt not found at $SCRIPT_DIR/requirements.txt"
    echo "  Skipping Python packages."
fi

# --------------------------------------------------
# 6. NVM + Node.js + Claude Code
# --------------------------------------------------
echo "[6/8] Installing NVM, Node.js LTS, and Claude Code..."
# Omarchy ships node + claude via mise; only bring in NVM when node is absent.
if ! command -v node &>/dev/null && [ ! -d "$HOME/.nvm" ]; then
    curl -o- https://raw.githubusercontent.com/nvm-sh/nvm/v0.39.7/install.sh | bash
fi
set +u  # nvm.sh trips nounset
export NVM_DIR="$HOME/.nvm"
# shellcheck source=/dev/null
[ -s "$NVM_DIR/nvm.sh" ] && source "$NVM_DIR/nvm.sh"
if ! command -v node &>/dev/null; then
    nvm install --lts
fi
if ! command -v claude &>/dev/null; then
    npm install -g @anthropic-ai/claude-code
    echo "  Installed Claude Code (run 'claude' to authenticate)"
fi
set -u

# --------------------------------------------------
# 7. Config files
# --------------------------------------------------
echo "[7/8] Deploying config files..."

# deploy SRC DST — copy, backing up a differing DST to DST.bak.<timestamp>.
TS="$(date +%Y%m%d-%H%M%S)"
deploy() {
    local src="$1" dst="$2"
    mkdir -p "$(dirname "$dst")"
    if [ -e "$dst" ] && ! cmp -s "$src" "$dst"; then
        cp "$dst" "$dst.bak.$TS"
        echo "  Backed up existing ${dst/#$HOME/\~} -> .bak.$TS"
    fi
    cp "$src" "$dst"
}

# .bashrc
if [ -f "$REPO_DIR/.bashrc" ]; then
    deploy "$REPO_DIR/.bashrc" "$HOME/.bashrc"
    echo "  Installed .bashrc"
fi

# .vimrc
if [ -f "$REPO_DIR/.vimrc" ]; then
    deploy "$REPO_DIR/.vimrc" "$HOME/.vimrc"
    echo "  Installed .vimrc"
fi

# .bash_profile
if [ -f "$REPO_DIR/.bash_profile" ]; then
    deploy "$REPO_DIR/.bash_profile" "$HOME/.bash_profile"
    echo "  Installed .bash_profile"
fi

# .tmux.conf
if [ -f "$REPO_DIR/.tmux.conf" ]; then
    deploy "$REPO_DIR/.tmux.conf" "$HOME/.tmux.conf"
    echo "  Installed .tmux.conf"
fi

# tmux pane-color script
if [ -f "$REPO_DIR/.config/tmux/pane-color.sh" ]; then
    mkdir -p "$HOME/.config/tmux/themes"
    deploy "$REPO_DIR/.config/tmux/pane-color.sh" "$HOME/.config/tmux/pane-color.sh"
    chmod +x "$HOME/.config/tmux/pane-color.sh"
    echo "  Installed .config/tmux/pane-color.sh"
fi

# TokyoNight Moon tmux theme
if [ -f "$REPO_DIR/.config/tmux/themes/tokyonight_moon.tmux" ]; then
    mkdir -p "$HOME/.config/tmux/themes"
    deploy "$REPO_DIR/.config/tmux/themes/tokyonight_moon.tmux" "$HOME/.config/tmux/themes/tokyonight_moon.tmux"
    echo "  Installed .config/tmux/themes/tokyonight_moon.tmux"
fi

# herdr keybindings (tmux-like workspace manager for AI agents); the herdr()
# monolithic-mode wrapper ships in .bashrc. Only config.toml is tracked —
# session.json / logs / state dirs are runtime data and stay local.
if [ -f "$REPO_DIR/.config/herdr/config.toml" ]; then
    mkdir -p "$HOME/.config/herdr"
    deploy "$REPO_DIR/.config/herdr/config.toml" "$HOME/.config/herdr/config.toml"
    echo "  Installed .config/herdr/config.toml"
fi

# Claude Code personal dotfiles — source: tracked claude/ ; target: ~/.claude/
# (the live ~/.claude working dir is gitignored in this repo; only these
#  deliberate config files are version-controlled, under claude/.)
if [ -f "$REPO_DIR/claude/settings.json" ]; then
    mkdir -p "$HOME/.claude"
    deploy "$REPO_DIR/claude/settings.json" "$HOME/.claude/settings.json"
    echo "  Installed ~/.claude/settings.json"
fi

# Claude Code status line script
if [ -f "$REPO_DIR/claude/statusline-command.sh" ]; then
    mkdir -p "$HOME/.claude"
    deploy "$REPO_DIR/claude/statusline-command.sh" "$HOME/.claude/statusline-command.sh"
    chmod +x "$HOME/.claude/statusline-command.sh"
    echo "  Installed ~/.claude/statusline-command.sh"
fi

# port-ai-skills command: symlink into ~/.local/bin (on PATH via .bashrc) so
# `port-ai-skills` works from any repo; a symlink tracks edits to the script.
if [ -f "$REPO_DIR/scripts/port-ai-skills.sh" ]; then
    mkdir -p "$HOME/.local/bin"
    ln -sfn "$REPO_DIR/scripts/port-ai-skills.sh" "$HOME/.local/bin/port-ai-skills"
    echo "  Linked ~/.local/bin/port-ai-skills -> scripts/port-ai-skills.sh"
fi

# Git identity: GitHub noreply address only (the Omarchy installer writes the
# address you type at install time; a private address leaks into every commit).
GIT_NOREPLY="4623144+awsaavedra@users.noreply.github.com"
if [ "$(git config --global user.email 2>/dev/null)" != "$GIT_NOREPLY" ]; then
    git config --global user.email "$GIT_NOREPLY"
    echo "  Set git user.email -> GitHub noreply address"
fi
if [ -z "$(git config --global user.name 2>/dev/null)" ]; then
    git config --global user.name "Alexander Saavedra"
fi

# Local Claude Code adapter: CLAUDE.md is gitignored (per-CLI file), so generate
# a pointer to the tracked, tool-agnostic AGENTS.md when absent. Lets Claude Code
# auto-load context on a fresh clone without committing a Claude-specific file.
if [ -f "$REPO_DIR/AGENTS.md" ] && [ ! -e "$REPO_DIR/CLAUDE.md" ]; then
    printf '# CLAUDE.md\n\nThis repo keeps agent context tool-agnostic in [AGENTS.md](AGENTS.md).\n\n@AGENTS.md\n' > "$REPO_DIR/CLAUDE.md"
    echo "  Generated CLAUDE.md adapter -> AGENTS.md"
fi


# --------------------------------------------------
# 7. Done
# --------------------------------------------------
echo "[8/8] Finalizing..."
touch "$STAMP"

echo ""
echo "============================================"
echo " Setup complete!"
echo "============================================"
echo ""
echo "Notes:"
echo "  - Log out and back in for the docker group to take effect."
echo "  - Run 'source ~/.bashrc' to reload your shell config."
echo "  - SDKMAN, NVM, and ~/.local/bin are on your PATH via .bashrc."
echo "  - Run 'claude' to authenticate Claude Code with your API key."
echo ""
