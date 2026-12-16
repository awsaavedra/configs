# Host context — Omarchy machine

Global agent context for every session on this machine (linked to `~/.claude/CLAUDE.md`, `~/.codex/AGENTS.md` by `setup.sh`). Source: `~/ai-configs/.ai/system/AGENTS.md` — edit there, not the link.

## Session conduct

Read and follow `~/ai-configs/.ai/rules.md`.

@~/ai-configs/.ai/rules.md

## Host

- Omarchy (Arch + Hyprland). `omarchy` skill for anything under `~/.config/` · `/usr/share/omarchy/` read-only (package-owned, overwritten on update).
- Prefer `omarchy <group> <action>` (`omarchy commands` lists them) · packages via `omarchy pkg add` / `omarchy pkg aur add`, not raw pacman/yay · `omarchy debug` only with `--no-sudo --print`.
- Privilege: `sudo` when a terminal can prompt · `pkexec` when it can't (agent, background).

## Snapshot protocol

- Before any system-level change — packages, `/etc`, system services, bootloader/initramfs, `omarchy refresh|reinstall|setup` — run `ai-snapshot "<reason>"`. `omarchy update` snapshots itself.
- No terminal → `ai-snapshot --polkit "<reason>"` (graphical prompt; the user approves). Never write the stamp yourself.
- One snapshot covers a work session: snapper keeps 5, so extra snapshots evict Omarchy's update snapshots. Never edit snapper config.
- Claude Code enforces this with a PreToolUse guard; other agents follow it by rule.
- Restore/boot runbook: `~/ai-configs/.ai/system/snapshots.md`.

## Where state lives

- System (`/`): snapper snapshots + text manifest `~/ai-configs/.ai/system/manifest/`. After a system change run `system-manifest`, then tell the user the diff is ready to review and commit — never commit it yourself.
- Home + dotfiles (`/home`, not snapshotted): git, `~/ai-configs`. Its README is the single home for that repo's conventions.
- Secrets, transcripts, session data: never in git.
