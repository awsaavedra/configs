#!/usr/bin/env bash
#
# setup.sh — personal Omarchy add-on (vim + vf/vr + personal agent rules). Idempotent; never overwrites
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
# (vf/vr/vg). Edits to the repo file apply on the next shell.
SOURCE_LINE="[[ -r \"$REPO_DIR/.bashrc\" ]] && source \"$REPO_DIR/.bashrc\""
# A line sourcing another clone's configs .bashrc is repointed, not duplicated.
STALE_RE='^\[\[ -r "[^"]*configs/\.bashrc" \]\] && source "[^"]*configs/\.bashrc"$'
if grep -qxF "$SOURCE_LINE" "$HOME/.bashrc" 2>/dev/null; then
    :
elif grep -qE "$STALE_RE" "$HOME/.bashrc" 2>/dev/null; then
    sed -i -E "s|$STALE_RE|$(printf '%s' "$SOURCE_LINE" | sed 's/[&|\\]/\\&/g')|" "$HOME/.bashrc"
    echo "  Repointed configs .bashrc source line in ~/.bashrc -> $REPO_DIR"
else
    printf '\n# vf / vr — from the configs repo\n%s\n' "$SOURCE_LINE" >> "$HOME/.bashrc"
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
# Claude Code config (status line comes from omarchy-assistant).
install_new "$REPO_DIR/claude/settings.json" "$HOME/.claude/settings.json"
# SSH: post-quantum key exchange only for GitHub (README Rules). ssh refuses a
# config others can write; 600 on whatever file is there.
install_new "$REPO_DIR/ssh/config" "$HOME/.ssh/config"
chmod 700 "$HOME/.ssh"
chmod 600 "$HOME/.ssh/config"

# port-ai-skills on PATH (Omarchy puts ~/.local/bin there); a symlink tracks edits.
mkdir -p "$HOME/.local/bin"
ln -sfn "$REPO_DIR/scripts/port-ai-skills.sh" "$HOME/.local/bin/port-ai-skills"

# --------------------------------------------------
# 3. Personal layer on top of omarchy-assistant (installed separately, see README)
# --------------------------------------------------
echo "[3/4] Personal agent rules + private manifest..."
# Global Claude context: omarchy-assistant adds its own import; this adds the personal rules.
RULES_IMPORT="@$REPO_DIR/.ai/rules.md"
CLAUDE_MD="$HOME/.claude/CLAUDE.md"
if [ -L "$CLAUDE_MD" ]; then
    KEPT+=("$CLAUDE_MD is a symlink — add: $RULES_IMPORT")
elif ! grep -qxF "$RULES_IMPORT" "$CLAUDE_MD" 2>/dev/null; then
    mkdir -p "$(dirname "$CLAUDE_MD")"
    printf '\n# Personal session rules (configs repo)\n%s\n' "$RULES_IMPORT" >> "$CLAUDE_MD"
    echo "  Added personal rules import to ~/.claude/CLAUDE.md"
fi

# omarchy-assistant's system-manifest writes here by default; point it into this private repo.
MANIFEST_LINK="${XDG_STATE_HOME:-$HOME/.local/state}/omarchy-assistant/manifest"
if [ ! -e "$MANIFEST_LINK" ] && [ ! -L "$MANIFEST_LINK" ]; then
    mkdir -p "$(dirname "$MANIFEST_LINK")" "$REPO_DIR/manifest"
    ln -s "$REPO_DIR/manifest" "$MANIFEST_LINK"
    echo "  Linked omarchy-assistant manifest -> $REPO_DIR/manifest"
elif [ "$(readlink -f "$MANIFEST_LINK")" != "$REPO_DIR/manifest" ]; then
    KEPT+=("$MANIFEST_LINK should link to $REPO_DIR/manifest")
fi

# --------------------------------------------------
# 4. Git identity + post-AI hashing policy + local agent adapter
# --------------------------------------------------
echo "[4/4] Git identity + hashing policy..."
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

# Post-AI hashing (README Rules): new repos start SHA-256; pushes from SHA-1
# repos fail via a config-based pre-push hook that runs alongside repo hooks.
if [ "$(git config --global init.defaultObjectFormat 2>/dev/null)" != sha256 ]; then
    git config --global init.defaultObjectFormat sha256
    echo "  Set git init.defaultObjectFormat -> sha256"
fi
PUSH_HOOK="$REPO_DIR/scripts/require-sha256-push.sh"
if [ "$(git config --global hook.post-ai-hashing.command 2>/dev/null)" != "$PUSH_HOOK" ]; then
    git config --global --replace-all hook.post-ai-hashing.event pre-push
    git config --global hook.post-ai-hashing.command "$PUSH_HOOK"
    echo "  Installed global pre-push hook: SHA-1 repos can't push"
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
