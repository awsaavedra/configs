# System snapshots

Runbook for humans + agents. Upstream: Omarchy manual → *System snapshots*.

## Scope

- Snapper config `root` = `/` (`@` subvolume) only. `/home`, `/var/log`, `/var/cache/pacman/pkg` are separate subvolumes — **not** snapshotted. Home/dotfiles are versioned in git (`~/ai-configs`); a restore never touches them.
- Omarchy snapshots on every `omarchy update`. Snapper keeps `NUMBER_LIMIT=5` (Omarchy-owned config — don't edit); each create runs `cleanup number`, so every extra snapshot pushes out an older update snapshot.

## Create

- `ai-snapshot "<reason>"` — wraps `omarchy snapshot create` (elevates with `sudo`). Without a terminal or cached sudo it exits 2; `--polkit` opts into the graphical polkit prompt, with root's PATH limited to system dirs. Logs `date | omarchy version | reason` to `~/.local/state/ai-configs/snapshots.log` (snapper's description is only the version). Skips while the last stamp is fresh; `-f` overrides. Stamp location + TTL (`AI_SNAPSHOT_TTL`): [`scripts/lib/snapshot-stamp.sh`](../../scripts/lib/snapshot-stamp.sh) — tmpfs, so a reboot clears it.
- List: `sudo snapper -c root list` · tracked copy in `manifest/snapshots` after `system-manifest`.

## Guard (Claude Code)

[`.ai/hooks/snapshot-guard.sh`](../hooks/snapshot-guard.sh), a PreToolUse hook on Bash, denies system-changing commands — package changes, Omarchy install/refresh/setup, privilege elevation, system service enablement, bootloader/initramfs; the script's `is_risky` is the authoritative list — until the stamp is fresh. Snapshot-taking and `omarchy update` pass; so does anything quoted or in a heredoc body. It also denies any command touching the stamp file, so an agent can't approve itself.

- **Accident guard, not a security boundary:** `bash -c "…"` / `eval` aren't inspected. Claude Code's permission prompts remain the control.
- **Fails secure:** a missing `jq` or stamp library blocks Bash (exit 2) rather than passing everything.
- **Bypass:** `AI_SNAPSHOT_GUARD=off` in the environment Claude Code starts with (a per-command prefix doesn't reach the hook).
- Other agents follow the protocol by rule (`AGENTS.md`).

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
