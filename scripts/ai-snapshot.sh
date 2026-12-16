#!/usr/bin/env bash
#
# ai-snapshot "<reason>" [--force] — take an Omarchy system snapshot before a
# system-level change, stamp it for the Claude Code guard, log the reason.
# Skips when one was taken within AI_SNAPSHOT_TTL seconds (default 4h): snapper
# keeps only 5, so extra snapshots evict Omarchy's update snapshots.
# Runbook: .ai/system/snapshots.md.
#
set -euo pipefail

TTL="${AI_SNAPSHOT_TTL:-14400}"
STAMP_DIR="${XDG_RUNTIME_DIR:-/run/user/$(id -u)}/ai-configs"
STAMP="$STAMP_DIR/last-snapshot"
LOG="${XDG_STATE_HOME:-$HOME/.local/state}/ai-configs/snapshots.log"

FORCE=0 REASON=""
while [ $# -gt 0 ]; do
    case "$1" in
        --force) FORCE=1; shift ;;
        -h|--help) sed -n '3,7p' "$0" | sed 's/^# \{0,1\}//'; exit 0 ;;
        -*) echo "unknown flag: $1" >&2; exit 1 ;;
        *) REASON="${REASON:+$REASON }$1"; shift ;;
    esac
done
[ -n "$REASON" ] || { echo "usage: ai-snapshot \"<reason>\" [--force]" >&2; exit 1; }

if [ "$FORCE" -eq 0 ] && [ -f "$STAMP" ]; then
    age=$(( $(date +%s) - $(stat -c %Y "$STAMP") ))
    if [ "$age" -lt "$TTL" ]; then
        echo "Recent snapshot exists ($((age / 60)) min ago: $(cat "$STAMP")) — skipping. --force to take another."
        exit 0
    fi
fi

# omarchy-snapshot elevates with sudo itself; without a terminal or cached
# sudo there's no one to type the password, so go through polkit instead.
if sudo -n true 2>/dev/null || [ -t 0 ]; then
    omarchy-snapshot create
else
    pkexec env PATH="$PATH" OMARCHY_PATH="${OMARCHY_PATH:-/usr/share/omarchy}" omarchy-snapshot create
fi

mkdir -p "$STAMP_DIR" "$(dirname "$LOG")"
printf '%s\n' "$REASON" > "$STAMP"
printf '%s | %s | %s\n' "$(date -Is)" "$(omarchy-version 2>/dev/null || echo unknown)" "$REASON" >> "$LOG"
echo "Snapshot taken: $REASON"
