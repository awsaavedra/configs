#!/usr/bin/env bash
#
# setup.sh — minimal Omarchy add-on (vim + vf/vr + AI system layer). Idempotent; never overwrites
# an existing file. What it does and why: README.md "Setup details".
#
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO_DIR="$(cd "$SCRIPT_DIR/.." && pwd)"

if ! command -v pacman &>/dev/null || [ ! -d /usr/share/omarchy ]; then
    echo "setup.sh targets Omarchy (Arch) only — no Omarchy install found." >&2
    exit 1
fi

# --------------------------------------------------
# 1. Packages — only what vf/vr need (fzf + ripgrep ship with Omarchy; vim doesn't)
# --------------------------------------------------
echo "[1/4] Packages: vim fzf ripgrep..."
# No -Syu here: Omarchy upgrades go through omarchy-update.
sudo pacman -S --needed --noconfirm vim fzf ripgrep \
    || { echo "  pacman failed — run 'omarchy-update' and re-run."; exit 1; }

# --------------------------------------------------
# 2. Shell + dotfiles
# --------------------------------------------------
echo "[2/4] Shell and dotfiles..."

# ~/.bashrc stays Omarchy's; append one line sourcing the repo's add-on
# (vf/vr/vg, herdr wrapper). Edits to the repo file apply on the next shell.
SOURCE_LINE="[[ -r \"$REPO_DIR/.bashrc\" ]] && source \"$REPO_DIR/.bashrc\""
# A line sourcing another clone's configs .bashrc is repointed, not duplicated.
STALE_RE='^\[\[ -r "[^"]*configs/\.bashrc" \]\] && source "[^"]*configs/\.bashrc"$'
if grep -qxF "$SOURCE_LINE" "$HOME/.bashrc" 2>/dev/null; then
    :
elif grep -qE "$STALE_RE" "$HOME/.bashrc" 2>/dev/null; then
    sed -i -E "s|$STALE_RE|$(printf '%s' "$SOURCE_LINE" | sed 's/[&|\\]/\\&/g')|" "$HOME/.bashrc"
    echo "  Repointed configs .bashrc source line in ~/.bashrc -> $REPO_DIR"
else
    printf '\n# vf / vr / herdr — from the configs repo\n%s\n' "$SOURCE_LINE" >> "$HOME/.bashrc"
    echo "  Added configs .bashrc source line to ~/.bashrc"
fi

# install_new SRC DST — copy only when DST is absent; a differing DST is kept
# and listed at the end for a manual merge.
KEPT=()
install_new() {
    local src="$1" dst="$2"
    if [ ! -e "$dst" ]; then
        mkdir -p "$(dirname "$dst")"
        cp "$src" "$dst"
        echo "  Installed ${dst/#$HOME/\~}"
    elif ! cmp -s "$src" "$dst"; then
        KEPT+=("diff $src ${dst/#$HOME/\~}")
    fi
}

install_new "$REPO_DIR/.vimrc" "$HOME/.vimrc"
# Claude Code config: the statusline script is only useful with this settings.json.
if [ ! -e "$HOME/.claude/settings.json" ]; then
    install_new "$REPO_DIR/claude/statusline-command.sh" "$HOME/.claude/statusline-command.sh"
fi
install_new "$REPO_DIR/claude/settings.json" "$HOME/.claude/settings.json"

# port-ai-skills on PATH (Omarchy puts ~/.local/bin there); a symlink tracks edits.
mkdir -p "$HOME/.local/bin"
ln -sfn "$REPO_DIR/scripts/port-ai-skills.sh" "$HOME/.local/bin/port-ai-skills"

# --------------------------------------------------
# 3. AI system layer — README "System (snapshots + manifest)"
# --------------------------------------------------
echo "[3/4] AI system layer..."
ln -sfn "$REPO_DIR/scripts/ai-snapshot.sh" "$HOME/.local/bin/ai-snapshot"
ln -sfn "$REPO_DIR/scripts/system-manifest.sh" "$HOME/.local/bin/system-manifest"

# Global agent context: link each CLI's user-level context file where absent.
for dst in "$HOME/.claude/CLAUDE.md" "$HOME/.codex/AGENTS.md"; do
    src="$REPO_DIR/.ai/system/AGENTS.md"
    if [ ! -e "$dst" ] && [ ! -L "$dst" ]; then
        mkdir -p "$(dirname "$dst")"
        ln -s "$src" "$dst"
        echo "  Linked ${dst/#$HOME/\~} -> .ai/system/AGENTS.md"
    elif [ "$(readlink -f "$dst")" != "$src" ]; then
        KEPT+=("diff $src ${dst/#$HOME/\~}")
    fi
done

# Omarchy post-update hook (omarchy hook install copies, so compare first).
HOOK_SRC="$REPO_DIR/.ai/hooks/50-ai-configs-manifest"
if ! cmp -s "$HOOK_SRC" "$HOME/.config/omarchy/hooks/post-update.d/50-ai-configs-manifest"; then
    omarchy hook install post-update "$HOOK_SRC"
    echo "  Installed Omarchy post-update hook 50-ai-configs-manifest"
fi

# The hook shim and claude/settings.json reference ~/ai-configs directly.
if [ "$REPO_DIR" != "$HOME/ai-configs" ]; then
    echo "  WARNING: repo is at $REPO_DIR, but the snapshot guard and post-update hook expect ~/ai-configs"
fi

# --------------------------------------------------
# 4. Git identity + local agent adapter
# --------------------------------------------------
echo "[4/4] Git identity..."
# GitHub noreply address only (the Omarchy installer writes the address typed
# at install time; a private address leaks into every commit).
GIT_NOREPLY="4623144+awsaavedra@users.noreply.github.com"
if [ "$(git config --global user.email 2>/dev/null)" != "$GIT_NOREPLY" ]; then
    git config --global user.email "$GIT_NOREPLY"
    echo "  Set git user.email -> GitHub noreply address"
fi
if [ -z "$(git config --global user.name 2>/dev/null)" ]; then
    git config --global user.name "Alexander Saavedra"
fi

# CLAUDE.md is gitignored (per-CLI file): generate a pointer to AGENTS.md.
if [ ! -e "$REPO_DIR/CLAUDE.md" ]; then
    printf '# CLAUDE.md\n\nThis repo keeps agent context tool-agnostic in [AGENTS.md](AGENTS.md).\n\n@AGENTS.md\n' > "$REPO_DIR/CLAUDE.md"
    echo "  Generated CLAUDE.md adapter -> AGENTS.md"
fi

echo ""
echo "Done. Open a new terminal (or 'source ~/.bashrc') for vf / vr."
if [ "${#KEPT[@]}" -gt 0 ]; then
    echo "Kept existing files (not overwritten) — merge by hand if wanted:"
    printf '  %s\n' "${KEPT[@]}"
fi
