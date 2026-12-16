# shellcheck shell=bash
# Snapshot stamp — the one home for where ai-snapshot records a snapshot and
# how long it counts as fresh. Sourced by scripts/ai-snapshot.sh and
# .ai/hooks/snapshot-guard.sh.

# 4h: one snapshot per work session. Snapper keeps NUMBER_LIMIT=5, so extra
# snapshots evict Omarchy's update snapshots.
readonly SNAPSHOT_TTL_DEFAULT_SECONDS=14400
SNAPSHOT_TTL_SECONDS="${AI_SNAPSHOT_TTL:-$SNAPSHOT_TTL_DEFAULT_SECONDS}"
# tmpfs: cleared on reboot, which is right after a snapshot restore.
SNAPSHOT_STAMP_DIR="${XDG_RUNTIME_DIR:-/run/user/$(id -u)}/ai-configs"
SNAPSHOT_STAMP="$SNAPSHOT_STAMP_DIR/last-snapshot"

stamp_age_seconds() {
    echo $(( $(date +%s) - $(stat -c %Y "$SNAPSHOT_STAMP") ))
}

stamp_is_fresh() {
    [ -f "$SNAPSHOT_STAMP" ] && [ "$(stamp_age_seconds)" -lt "$SNAPSHOT_TTL_SECONDS" ]
}

write_stamp() {
    mkdir -p "$SNAPSHOT_STAMP_DIR" && chmod 700 "$SNAPSHOT_STAMP_DIR"
    printf '%s\n' "$1" > "$SNAPSHOT_STAMP"
}
