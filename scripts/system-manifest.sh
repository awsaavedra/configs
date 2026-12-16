#!/usr/bin/env bash
#
# system-manifest [-o|--out DIR] — write this machine's system state as sorted text into
# .ai/system/manifest/ (or --out DIR) so git diffs show real change only.
# No prompts (snapper list needs cached sudo, else skipped); never runs git.
# Context: .ai/system/snapshots.md, README "System".
#
set -euo pipefail

REPO_DIR="$(cd "$(dirname "$(readlink -f "${BASH_SOURCE[0]}")")/.." && pwd)"
OUT="$REPO_DIR/.ai/system/manifest"

while [ $# -gt 0 ]; do
    case "$1" in
        -o|--out) OUT="${2:?--out needs a directory}"; shift 2 ;;
        -h|--help) sed -n '3,7p' "$0" | sed 's/^# \{0,1\}//'; exit 0 ;;
        *) echo "unknown argument: $1" >&2; exit 1 ;;
    esac
done
mkdir -p "$OUT"

# write NAME — stdin to $OUT/NAME, only rewriting when content changed.
write() {
    local tmp; tmp="$(mktemp)"
    cat > "$tmp"
    if cmp -s "$tmp" "$OUT/$1"; then rm -f "$tmp"; else mv "$tmp" "$OUT/$1"; echo "  updated $1"; fi
}

{ omarchy-version 2>/dev/null || echo unknown; } | write omarchy-version
pacman -Qqen | sort | write packages-explicit
{ pacman -Qqem || true; } | sort | write packages-aur
systemctl list-unit-files --state=enabled --no-legend --no-pager | awk '{print $1}' | sort | write services-system
systemctl --user list-unit-files --state=enabled --no-legend --no-pager | awk '{print $1}' | sort | write services-user

# Installed Omarchy hooks (samples excluded).
( cd "$HOME/.config/omarchy/hooks" 2>/dev/null && find . -mindepth 1 -not -type d -not -name '*.sample' | sed 's|^\./||' | sort ) | write omarchy-hooks

# Agent skill links per CLI: dir/skill -> target (real dirs marked local).
for d in .claude/skills .codex/skills .agents/skills .pi/agent/skills .hermes/skills .gemini/config/skills; do
    [ -d "$HOME/$d" ] || continue
    for s in "$HOME/$d"/*; do
        [ -e "$s" ] || [ -L "$s" ] || continue
        [ "$(basename "$s")" = synced ] && continue  # Claude-managed cloud sync bucket
        if [ -L "$s" ]; then echo "$d/$(basename "$s") -> $(readlink "$s")"; else echo "$d/$(basename "$s") (local)"; fi
    done
done | sort | write agent-skills

if sudo -n true 2>/dev/null; then
    sudo -n snapper -c root --csvout list --columns number,date,description | write snapshots
else
    echo "  skipped snapshots (needs cached sudo: run 'sudo -v' first)"
fi
