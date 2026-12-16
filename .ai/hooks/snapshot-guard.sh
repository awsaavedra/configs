#!/usr/bin/env bash
#
# Claude Code PreToolUse hook (matcher: Bash). Denies system-changing commands
# until `ai-snapshot` has stamped a fresh snapshot.
# Accident guard, NOT a security boundary: quoted strings and heredoc bodies
# are ignored (so commit messages and docs that mention a command pass), and
# `bash -c "…"` / eval are not inspected. Claude Code's permission prompts stay
# the real control. Bypass (set in the harness env, not per command):
# AI_SNAPSHOT_GUARD=off. Runbook: .ai/system/snapshots.md.
#
set -uo pipefail

[ "${AI_SNAPSHOT_GUARD:-on}" = off ] && exit 0

HOOK_DIR="$(cd "$(dirname "$(readlink -f "${BASH_SOURCE[0]}")")" && pwd)"
# shellcheck source=SCRIPTDIR/../../scripts/lib/snapshot-stamp.sh
source "$HOOK_DIR/../../scripts/lib/snapshot-stamp.sh" \
    || { echo "snapshot-guard: scripts/lib/snapshot-stamp.sh missing, blocking." >&2; exit 2; }

# Fail secure: exit 2 blocks the tool call and shows stderr to the agent.
if ! command -v jq >/dev/null; then
    echo "snapshot-guard: jq missing — cannot inspect commands, blocking. Install jq or set AI_SNAPSHOT_GUARD=off." >&2
    exit 2
fi

deny() {
    jq -n --arg r "$1" '{hookSpecificOutput: {hookEventName: "PreToolUse", permissionDecision: "deny", permissionDecisionReason: $r}}'
    exit 0
}

# Strip heredoc bodies and quoted strings; one simple command per output line.
simple_commands() {
    awk '
        skip { t = $0; sub(/^[ \t]+/, "", t); if (t == delim) skip = 0; next }
        match($0, /<<-?[ \t]*["\047]?[A-Za-z_][A-Za-z0-9_]*/) {
            delim = substr($0, RSTART, RLENGTH); sub(/^<<-?[ \t]*["\047]?/, "", delim); skip = 1
        }
        { print }' \
    | sed -E "s/'[^']*'//g; s/\"([^\"\\\\]|\\\\.)*\"//g" \
    | tr ';|&()`' '\n'
}

# Drop leading env assignments and transparent wrappers; print the rest.
strip_wrappers() {
    while [ $# -gt 0 ]; do
        case "$1" in
            *=*|command|exec|time|nohup|env|then|do|else|'{'|'!') shift ;;
            *) break ;;
        esac
    done
    printf '%s\n' "$@"
}

# Commands that elevate but only to take the snapshot / run the self-snapshotting update.
is_allowed() {
    case "${1##*/}" in
        ai-snapshot|ai-snapshot.sh|omarchy-snapshot|omarchy-update) return 0 ;;
        omarchy) [[ ${2:-} == snapshot || ${2:-} == update ]] ;;
        *) return 1 ;;
    esac
}

elevation_is_risky() {
    while [ $# -gt 0 ] && [[ $1 == -* ]]; do shift; done
    [ $# -eq 0 ] && return 0
    local inner; mapfile -t inner < <(strip_wrappers "$@")
    ! is_allowed "${inner[@]}"
}

# -S with only read-only modifiers (search/info/list/groups/print) is a query.
package_manager_is_risky() {
    local tool="$1"; shift
    [ "$tool" != pacman ] && [ $# -eq 0 ] && return 0  # bare yay/paru = full upgrade
    local arg
    for arg in "$@"; do
        case "$arg" in
            -S*) [[ $arg =~ ^-S[silgp]+$ ]] || return 0 ;;
            -R*|-U*|-D*|--sync|--remove|--upgrade|--database) return 0 ;;
        esac
    done
    return 1
}

systemctl_is_risky() {
    [[ " $* " == *" --user "* ]] && return 1
    [[ " $* " =~ \ (enable|disable|mask|unmask)\  ]]
}

is_risky() {
    local cmd="${1##*/}"; shift
    [[ " $* " == *" --help "* || " $* " == *" -h "* ]] && return 1
    case "$cmd" in
        sudo|pkexec|doas|run0) elevation_is_risky "$@" ;;
        pacman|yay|paru) package_manager_is_risky "$cmd" "$@" ;;
        omarchy) [[ ${1:-} =~ ^(pkg|install|remove|uninstall|refresh|reinstall|setup)$ ]] ;;
        omarchy-pkg-*|omarchy-install*|omarchy-remove*|omarchy-refresh*|omarchy-reinstall*|omarchy-setup*) return 0 ;;
        systemctl) systemctl_is_risky "$@" ;;
        mkinitcpio|limine*|bootctl) return 0 ;;
        *) return 1 ;;
    esac
}

command_text="$(jq -r '.tool_input.command // empty')"
[ -n "$command_text" ] || exit 0

# The stamp is ai-snapshot's alone — an agent forging it would self-approve.
if [[ $command_text == *last-snapshot* ]]; then
    deny "Writing the snapshot stamp directly is not allowed. Run: ai-snapshot \"<reason>\""
fi

stamp_is_fresh && exit 0

while IFS= read -r segment; do
    read -r -a words <<< "$segment"
    [ ${#words[@]} -eq 0 ] && continue
    mapfile -t words < <(strip_wrappers "${words[@]}")
    [ ${#words[@]} -eq 0 ] && continue
    if is_risky "${words[@]}"; then
        deny "System change without a recent snapshot (matched: ${segment# }). Run: ai-snapshot \"<reason>\" — then retry. Runbook: ~/ai-configs/.ai/system/snapshots.md"
    fi
done < <(printf '%s\n' "$command_text" | simple_commands)
exit 0
