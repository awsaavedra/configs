# System snapshots

Runbook for humans + agents. Upstream: Omarchy manual → *System snapshots*.

## Scope

- Snapper config `root` = `/` (`@` subvolume) only. `/home`, `/var/log`, `/var/cache/pacman/pkg` are separate subvolumes — **not** snapshotted. Home/dotfiles are versioned in git (`~/ai-configs`); a restore never touches them.
- Omarchy snapshots on every `omarchy update`. Snapper keeps `NUMBER_LIMIT=5` (Omarchy-owned config — don't edit); each create runs `cleanup number`, so every extra snapshot pushes out an older update snapshot.

## Create

- `ai-snapshot "<reason>"` — wraps `omarchy snapshot create`; `sudo` with a terminal, `pkexec` (polkit dialog) without. Logs `date | omarchy version | reason` to `~/.local/state/ai-configs/snapshots.log` (snapper's description is only the version). Skips if one was taken within `AI_SNAPSHOT_TTL` seconds (default 14400); `--force` overrides.
- Stamp `$XDG_RUNTIME_DIR/ai-configs/last-snapshot` (tmpfs — cleared on reboot) is what the guard reads.
- List: `sudo snapper -c root list` · tracked copy in `manifest/snapshots` after `system-manifest`.

## Guard (Claude Code)

`.ai/hooks/snapshot-guard.sh`, a PreToolUse hook on Bash, denies system-changing commands (pacman/yay/paru `-S/-R/-U`, `omarchy pkg|install|remove|refresh|reinstall|setup`, `sudo`, `pkexec`, system `systemctl enable|disable|mask`, `mkinitcpio`, `limine*`) until a snapshot stamp is fresh. Allowed through: `ai-snapshot`, `omarchy snapshot`, `omarchy update`, read-only queries. Bypass for one shell: `AI_SNAPSHOT_GUARD=off`. Other agents: protocol by rule in `AGENTS.md`.

## Boot / restore

Which backend: `omarchy-boot-backend` if it exists; absent (Omarchy ≤ 4.5) → **Limine**.

**Limine** (this machine as of Omarchy 4.5.0):
- Reboot, press any key as Limine starts to show the hidden menu, pick the snapshot by date + version (bottom-left).
- To make the booted snapshot permanent: `omarchy snapshot restore` (→ `limine-snapper-restore`).

**systemd-boot** (new UEFI installs; older installs after Setup › Security › Secure Boot):
- Omarchy menu › System › Snapshots, or hold Space at boot (newest first).
- A booted snapshot has a throwaway overlay — changes vanish at next reboot until restored.
- `omarchy-snapshot list` · `boot N` (once) · `restore N` (at next restart) · `restore --cancel` · `restore backup` (undo; old system stays in the menu as *Before restore*).

**Warning:** the Secure Boot move to systemd-boot is one-way and **deletes all existing snapshots**. Confirm none are needed first.

## After a restore

`/home` is unchanged, so `~/ai-configs` may describe a newer system than the one running. Run `system-manifest` and `git diff .ai/system/manifest/` to see the drift.
