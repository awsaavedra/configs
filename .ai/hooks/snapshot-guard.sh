#!/usr/bin/env bash
#
# Claude Code PreToolUse hook (matcher: Bash). Denies system-changing commands
# until `ai-snapshot` has stamped a fresh snapshot. Accident guard, not a
# sandbox: quoted strings and heredoc bodies are ignored, so text that merely
# mentions a command (commit messages, docs) passes. Bypass:
# AI_SNAPSHOT_GUARD=off. Runbook: .ai/system/snapshots.md.
#
set -uo pipefail

[ "${AI_SNAPSHOT_GUARD:-on}" = off ] && exit 0

TTL="${AI_SNAPSHOT_TTL:-14400}"
STAMP="${XDG_RUNTIME_DIR:-/run/user/$(id -u)}/ai-configs/last-snapshot"
if [ -f "$STAMP" ] && [ $(( $(date +%s) - $(stat -c %Y "$STAMP") )) -lt "$TTL" ]; then
    exit 0
fi

cmd="$(jq -r '.tool_input.command // empty' 2>/dev/null)" || exit 0
[ -n "$cmd" ] || exit 0

# Drop heredoc bodies, then quoted strings, then split into simple commands.
segments="$(printf '%s\n' "$cmd" \
    | awk '
        skip { t=$0; sub(/^[ \t]+/, "", t); if (t == delim) skip=0; next }
        match($0, /<<-?[ \t]*["\047]?[A-Za-z_][A-Za-z0-9_]*/) {
            d=substr($0, RSTART, RLENGTH); sub(/^<<-?[ \t]*["\047]?/, "", d); delim=d; skip=1
        }
        { print }' \
    | sed -E "s/'[^']*'//g; s/\"([^\"\\\\]|\\\\.)*\"//g" \
    | tr ';|&()`' '\n')"

risky() {
    local w=("$@") i=0
    # Skip env assignments and transparent wrappers.
    while [ $i -lt ${#w[@]} ]; do
        case "${w[$i]}" in
            *=*|command|exec|time|nohup|env|then|do|else|'{'|'!') i=$((i + 1)) ;;
            *) break ;;
        esac
    done
    local c="${w[$i]:-}" rest=("${w[@]:$((i + 1))}")
    c="${c##*/}"
    case " ${rest[*]} " in *" --help "*|*" -h "*) return 1 ;; esac
    case "$c" in
        sudo|pkexec|doas|run0)
            # Elevation is risky unless it only wraps something allowed.
            [ ${#rest[@]} -eq 0 ] && return 0
            local j=0
            while [ $j -lt ${#rest[@]} ] && [[ ${rest[$j]} == -* ]]; do j=$((j + 1)); done
            [ $j -ge ${#rest[@]} ] && return 0
            allowed "${rest[@]:$j}" && return 1
            return 0 ;;
        pacman|yay|paru)
            [ "$c" != pacman ] && [ ${#rest[@]} -eq 0 ] && return 0  # bare yay/paru = upgrade
            local a
            for a in "${rest[@]}"; do
                case "$a" in
                    -S*) [[ $a =~ ^-S[silgp]+$ ]] || return 0 ;;
                    -R*|-U*|-D*|--sync|--remove|--upgrade|--database) return 0 ;;
                esac
            done
            return 1 ;;
        omarchy)
            case "${rest[0]:-}" in pkg|install|remove|uninstall|refresh|reinstall|setup) return 0 ;; esac
            return 1 ;;
        omarchy-pkg-*|omarchy-install*|omarchy-remove*|omarchy-refresh*|omarchy-reinstall*|omarchy-setup*) return 0 ;;
        systemctl)
            case " ${rest[*]} " in *" --user "*) return 1 ;; esac
            case " ${rest[*]} " in *" enable "*|*" disable "*|*" mask "*|*" unmask "*) return 0 ;; esac
            return 1 ;;
        mkinitcpio|limine*|bootctl) return 0 ;;
    esac
    return 1
}

allowed() {
    while [ $# -gt 0 ] && { [ "$1" = env ] || [[ $1 == *=* ]]; }; do shift; done
    case "${1##*/}" in
        ai-snapshot|ai-snapshot.sh|omarchy-snapshot|omarchy-update) return 0 ;;
        omarchy) case "${2:-}" in snapshot|update) return 0 ;; esac ;;
    esac
    return 1
}

while IFS= read -r seg; do
    read -r -a words <<< "$seg"
    [ ${#words[@]} -eq 0 ] && continue
    if risky "${words[@]}"; then
        reason="System change without a recent snapshot (guard matched: ${seg# }). Run: ai-snapshot \"<reason>\" — then retry. Runbook: ~/ai-configs/.ai/system/snapshots.md"
        jq -n --arg r "$reason" '{hookSpecificOutput: {hookEventName: "PreToolUse", permissionDecision: "deny", permissionDecisionReason: $r}}'
        exit 0
    fi
done <<< "$segments"
exit 0
