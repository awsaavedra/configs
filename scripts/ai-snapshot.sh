#!/usr/bin/env bash
#
# ai-snapshot "<reason>" [-f|--force] [--polkit] — take an Omarchy system
# snapshot before a system-level change, stamp it for the Claude Code guard,
# log the reason. Skips while the last stamp is fresh (see lib/snapshot-stamp.sh).
# Exit: 0 taken or skipped · 1 usage · 2 no way to elevate · other: snapper failed.
# Runbook: .ai/system/snapshots.md.
#
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "$(readlink -f "${BASH_SOURCE[0]}")")" && pwd)"
# shellcheck source=SCRIPTDIR/lib/snapshot-stamp.sh
source "$SCRIPT_DIR/lib/snapshot-stamp.sh"

LOG="${XDG_STATE_HOME:-$HOME/.local/state}/ai-configs/snapshots.log"
# Root never resolves commands through the user's PATH (~/.local/bin, mise shims
# are user-writable): only system dirs + Omarchy's packaged bin.
ROOT_PATH="/usr/local/sbin:/usr/local/bin:/usr/bin:${OMARCHY_PATH:-/usr/share/omarchy}/bin"

usage() { echo "usage: ai-snapshot \"<reason>\" [-f|--force] [--polkit]" >&2; exit 1; }

force=0 polkit=0 reason=""
while [ $# -gt 0 ]; do
    case "$1" in
        -f|--force) force=1 ;;
        --polkit) polkit=1 ;;
        -h|--help) sed -n '3,8p' "$0" | sed 's/^# \{0,1\}//'; exit 0 ;;
        -*) echo "unknown flag: $1" >&2; usage ;;
        *) reason="${reason:+$reason }$1" ;;
    esac
    shift
done
[ -n "$reason" ] || usage

if [ "$force" -eq 0 ] && stamp_is_fresh; then
    echo "Recent snapshot exists ($(( $(stamp_age_seconds) / 60 )) min ago: $(cat "$SNAPSHOT_STAMP")) — skipping. -f to take another."
    exit 0
fi

# omarchy-snapshot elevates with sudo itself. Without a terminal or cached sudo
# nobody can answer the prompt: fail fast unless --polkit asks for the
# graphical polkit dialog (the human still approves).
if sudo -n true 2>/dev/null || [ -t 0 ]; then
    omarchy-snapshot create
elif [ "$polkit" -eq 1 ]; then
    pkexec env PATH="$ROOT_PATH" OMARCHY_PATH="${OMARCHY_PATH:-/usr/share/omarchy}" omarchy-snapshot create
else
    echo "No terminal and no cached sudo. Run in a terminal, 'sudo -v' first, or pass --polkit for a graphical prompt." >&2
    exit 2
fi

write_stamp "$reason"
mkdir -p "$(dirname "$LOG")"
printf '%s | %s | %s\n' "$(date -Is)" "$(omarchy-version 2>/dev/null || echo unknown)" "$reason" >> "$LOG"
echo "Snapshot taken: $reason"
