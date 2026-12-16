# ai-configs

## Project

Operating-system and AI configuration for [Omarchy](https://omarchy.org/): how AI agents operate an Omarchy machine (global agent context, snapshot-before-change protocol and guard, a versionable system manifest) plus a portable AI-instruction layer (rules + skills) to port into projects. Omarchy owns the desktop and shell defaults; this repo adds the minimum on top and works with Omarchy's own commands (`omarchy snapshot`, `omarchy hook install`), never against them.

## Quickstart

```bash
git clone <this-repo> ~/ai-configs && cd ~/ai-configs
bash scripts/setup.sh                          # Omarchy add-on: AI system layer + vf/vr (idempotent)
cd /path/to/project && port-ai-skills           # optional: port AI skills + rules into the current repo (asks: writing, coding, or both?)
port-ai-skills --skills debug,security /path/to/project   # …or pick only what you need
```

## Stack

Bash · Markdown. Target: Omarchy (Arch). No runtime, build graph, or dependencies — these are config files applied in place.

## Commands

- Bootstrap: `bash scripts/setup.sh` — see [Setup details](#setup-details).
- Port into a project: `port-ai-skills [--lane writing|coding|both] [--skills V] [--tool claude|ai|cursor] [--dry-run] [-q] [TARGET_DIR]` — see [Porting](#porting-port-ai-skills).
- Snapshot before a system change: `ai-snapshot "<reason>" [-f|--force] [--polkit]` — `omarchy snapshot create` + stamp for the Claude guard; skips while the last stamp is fresh. See [System](#system-snapshots--manifest).
- System manifest: `system-manifest [-o|--out DIR]` — rewrite `.ai/system/manifest/` (packages, services, hooks, agent-skill links, snapshots); review + commit the diff by hand. Runs automatically after `omarchy update` — see [System](#system-snapshots--manifest).
- Build / Test / Lint / Type-check: none — config repo. Validation is reading the file; lint non-trivial bash with `shellcheck`.

## Architecture

```
ai-configs/
├── .ai/                       # portable, CLI-agnostic AI layer
│   ├── README.md              #   tool-agnostic structure template + skill catalog
│   ├── rules.md               #   behavioral rules for any AI assistant, any project
│   ├── roadmap.md             #   open gaps in the skill suite
│   ├── system/                #   host-scoped (not ported): global agent context for the machine + snapshot runbook + manifest
│   ├── hooks/                 #   lifecycle scripts for the system layer (Claude guard, Omarchy post-update)
│   └── skills/                #   reusable SKILL.md clusters (losslessly compressed)
├── scripts/
│   ├── setup.sh               # Omarchy add-on bootstrap (idempotent)
│   ├── port-ai-skills.sh      # `port-ai-skills`: port skills + rules into another project (selective; auto-detects AI tool)
│   ├── ai-snapshot.sh         # `ai-snapshot`: Omarchy snapshot + guard stamp + reason log
│   ├── system-manifest.sh     # `system-manifest`: system state → .ai/system/manifest/ as sorted text
│   └── lib/snapshot-stamp.sh  # stamp path + freshness TTL, shared by ai-snapshot and the guard
├── claude/                    # Claude Code settings (dark theme, snapshot-guard hook) + status line `(git-branch) | model | ctx%` → ~/.claude/
├── .bashrc                    # shell add-on sourced from Omarchy's ~/.bashrc: vf, vr
├── .vimrc                     # vim config (vf/vr open files in vim)
└── AGENTS.md                  # session context for any AI agent (CLAUDE.md is a gitignored local pointer)
```

The `skills/` subdirectory is the portable unit — pluck a `SKILL.md` into another project's `.ai/skills/` or `.claude/skills/`, or run `port-ai-skills` to copy the whole layer.

## Rules

- **Minimal installs.** `setup.sh` installs only what this repo's own configs need (vim, fzf, ripgrep) and never overwrites an existing file — Omarchy owns the rest. No language toolchains or per-project tooling; each project brings its own.
- **Atomic docs.** Update `README.md` / `.ai/README.md` in the same commit as the thing they describe (`.ai/skills/software-engineering/SKILL.md` Documentation rules).
- **No volatile enumerations.** No counts or exhaustive lists of growing collections (e.g. the skill set) — they go stale silently.
- **Compressed skills.** `SKILL.md` files use separator-style inline lists, no prose padding; match the existing style.
- **No internet without permission** (`.ai/rules.md` rule 0 — the behavioral rules for any AI assistant, any project); secrets never enter the repo.
- **CLI-agnostic, PII-safe.** The portable layer is `.ai/` + `AGENTS.md`. Per-CLI harness dirs (`.claude/`, `.cursor/`, `.copilot/`, …) and the generated `CLAUDE.md` pointer are gitignored — they carry session data / credentials and must never be committed.
- IMPORTANT: this is a storage repo, not application code — most changes are single-file dotfile/`SKILL.md` tweaks. Don't add build systems, frameworks, or a test harness.

## Workflow

- **Approach.** Smallest change that works; match surrounding style. Describe the approach and ask before large or lossy changes; small dotfile tweaks act directly.
- **Commits.** `#type, what; what; what` — type ∈ `add`/`fix`/`doc`/`refactor`/`stabilize`/`edit`, clauses semicolon-separated. No Co-Authored-By trailer.
- **Testing.** Reason about shell/vim/markdown correctness by reading; functionally test scripts (e.g. `port-ai-skills.sh`) against throwaway temp dirs.

## Design Principles

Pluck-as-needed · tool-agnostic (the AI layer maps onto Claude Code / Cursor / Codex / Copilot) · idempotent (`setup.sh` and `port-ai-skills` re-run safely) · local-first and non-destructive (writes only where told; never overwrites existing files; self-port guards prevent surprises) · read-only reference for the outside world.

## Out of scope

- Not a deployable product, library, or application code.
- Secrets and session data (see Rules).
- Desktop, terminal, and editor theming — Omarchy owns those (`omarchy` skill).
- `.bashrc` / `.vimrc` are small personal add-ons — fork and adjust.

---

## Reference

### Setup details

`setup.sh` (Omarchy only; idempotent — a second run changes nothing):

1. `pacman -S --needed vim fzf ripgrep` — fzf and ripgrep ship with Omarchy, so usually only vim is new. No `-Syu` (run `omarchy-update` first if it fails).
2. Appends one line to Omarchy's `~/.bashrc` sourcing this repo's `.bashrc` (`vf`/`vr`/`vg`) — edits to the repo file apply in the next shell; a line sourcing another clone's `configs/.bashrc` is repointed, not duplicated. Installs `.vimrc` and the Claude Code config (`claude/` → `~/.claude/`) **only where absent**; a differing existing file is kept and listed at the end with the `diff` command to merge by hand. Links `port-ai-skills` into `~/.local/bin`.
3. AI system layer ([System](#system-snapshots--manifest)): links `ai-snapshot` + `system-manifest` into `~/.local/bin`; symlinks `.ai/system/AGENTS.md` to `~/.claude/CLAUDE.md` and `~/.codex/AGENTS.md` where absent (a differing file is kept and listed); installs the Omarchy post-update hook via `omarchy hook install` when missing or changed. Warns if the repo isn't at `~/ai-configs` (the hook shim and guard path expect it).
4. Sets the global git `user.email` to the GitHub noreply address (the Omarchy installer otherwise writes whatever address was typed at install); generates the local `CLAUDE.md` adapter.

### System (snapshots + manifest)

How AI agents operate this Omarchy machine. Snapper snapshots cover `/` only; `/home` is versioned here in git. [`.ai/system/AGENTS.md`](.ai/system/AGENTS.md) is the global agent context — Omarchy conventions, privilege, the snapshot protocol (`ai-snapshot "<reason>"` before any system change), and pulls in `.ai/rules.md`. [`.ai/system/snapshots.md`](.ai/system/snapshots.md) is the create / boot / restore runbook for both boot backends (Limine, systemd-boot).

`ai-snapshot` takes the snapshot and stamps it; Claude Code's PreToolUse hook [`.ai/hooks/snapshot-guard.sh`](.ai/hooks/snapshot-guard.sh) (wired in `claude/settings.json`) denies system-changing commands until the stamp is fresh — an accident guard, not a security boundary. Stamp + TTL live in one place, `scripts/lib/snapshot-stamp.sh`; details in `snapshots.md`.

`system-manifest` writes the system's state as sorted, timestamp-free text — Omarchy version, explicit + AUR packages, enabled system/user units, installed Omarchy hooks, agent-skill links, snapper list (when sudo is cached) — so `git diff .ai/system/manifest/` shows exactly what changed. The Omarchy post-update hook [`.ai/hooks/50-ai-configs-manifest`](.ai/hooks/50-ai-configs-manifest) (installed by `setup.sh` via `omarchy hook install`) reruns it after every update. It writes, never commits.

### Shell functions

`vf` (fzf-pick a file, open in vim) · `vr <regex>` (ripgrep → fzf-select → open at the matched line; alias `vg`).

### Porting (`port-ai-skills`)

One command to port **only the AI skills you need** (+ rules) into another project (a how-to sits at the top of the script). `cd` into the target and run `port-ai-skills` (target defaults to the current dir; on `PATH` via setup.sh). Run `port-ai-skills --list` to see what's available. With no selection flag it asks one question — *Is this repository for writing, coding, or both?* — as a 3-option menu (↑/↓ or j/k + Enter, or 1/2/3): `writing` → Writing + Both lane skills, `coding` → Software + Both, `both` → every skill (lanes read from the [`.ai/README.md`](.ai/README.md) catalog). `--lane writing|coding|both` answers it non-interactively; with no TTY and no flag it ports every skill. Every skills port also copies the `.ai/` context docs — `README.md` (catalog), `readme-template.md`, `rules.md` — into the target's `.ai/` (`roadmap.md` stays; it's this repo's backlog). Skills + the `rules.md` wiring land per the target's auto-detected AI tool:

| Target has | Skills land in | Rules land in |
|---|---|---|
| `.claude/` | `.claude/skills/` | managed block in `CLAUDE.md` |
| `.cursor/` | `.ai/skills/` | `.cursor/rules/configs.mdc` |
| `AGENTS.md` or `.ai/` | `.ai/skills/` | managed block in `AGENTS.md` |
| none of the above | `.ai/skills/` | managed block in `AGENTS.md` |

`--skills debug,security` (or `all`) picks exact clusters instead of a lane (plus `rules.md` unless `--no-rules`).

Idempotent — re-run to re-sync; identical files are skipped (`unchanged`) and the rules block is never duplicated. A target file that differs from the configs version (local edit or upstream change) triggers a warning and a choice: back up to `<file>.bak.<timestamp>` + update, force update, skip, or view the diff (uppercase = all remaining); `--backup` / `--force` preset it, and with no TTY it's kept with a warning — never silently overwritten. Other flags: `--tool` forces a layout, `--dry-run` previews, `-q` quiets. Exit codes: 0 ok · 1 usage · 2 target missing · 3 source missing.
