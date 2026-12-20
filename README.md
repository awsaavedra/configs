# configs

## Project

Personal configuration on top of [Omarchy](https://omarchy.org/) and omarchy-assistant (the separate public OS-level agent layer: host context, snapshot guard, system manifest — installed separately). This repo holds what is personal: shell/vim add-ons, Claude Code settings, the portable AI-instruction layer (rules + skills) to port into projects, and this machine's private system manifest. Omarchy owns the desktop and shell defaults; this repo adds the minimum on top.

## Quickstart

```bash
bash ~/omarchy-assistant/install.sh                   # first: the OS-level agent layer (separate public repo)
git clone <this-repo> ~/workspace/configs && cd ~/workspace/configs
bash scripts/setup.sh                          # personal add-on: vf/vr, personal rules, private manifest (idempotent)
cd /path/to/project && port-ai-skills           # optional: port AI skills + rules into the current repo (asks: writing, coding, or both?)
port-ai-skills --skills debug,security /path/to/project   # …or pick only what you need
```

## Stack

Bash · Markdown. Target: Omarchy (Arch). No runtime, build graph, or dependencies — these are config files applied in place.

## Commands

- Bootstrap: `bash scripts/setup.sh` — see [Setup details](#setup-details).
- Port into a project: `port-ai-skills [--lane writing|coding|both] [--skills V] [--tool claude|ai|cursor] [--dry-run] [-q] [TARGET_DIR]` — see [Porting](#porting-port-ai-skills).
- System manifest (omarchy-assistant's `system-manifest`, auto-run after `omarchy update`): writes into `manifest/` here via the symlink setup.sh creates — review `git diff manifest/` and commit by hand.
- Build / Test / Lint / Type-check: none — config repo. Validation is reading the file; lint non-trivial bash with `shellcheck`.

## Architecture

- `.ai/README.md` → tool-agnostic structure template + skill catalog
- `.ai/rules.md` → behavioral rules for any AI assistant, any project
- `.ai/readme-template.md` → README skeleton for new projects
- `.ai/roadmap.md` → open gaps in the skill suite
- `.ai/skills/` → reusable SKILL.md clusters (losslessly compressed)
- `scripts/setup.sh` → personal add-on bootstrap (idempotent)
- `scripts/require-sha256-push.sh` → global pre-push hook: SHA-1 repos push only to private destinations (post-AI hashing policy)
- `scripts/port-ai-skills.sh` → `port-ai-skills`: port skills + rules into another project (selective; auto-detects AI tool)
- `manifest/` → this machine's system state (omarchy-assistant `system-manifest` output) — private
- `claude/` → Claude Code settings (dark theme, omarchy-assistant snapshot-guard hook) + status line `(git-branch) | model | ctx%` → `~/.claude/`
- `.bashrc` → shell add-on sourced from Omarchy's `~/.bashrc`: vf, vr
- `.vimrc` → vim config (vf/vr open files in vim)
- `ssh/config` → `~/.ssh/config`: GitHub SSH uses post-quantum key exchange only (`mlkem768x25519-sha256`; no classical fallback)
- `AGENTS.md` → session context for any AI agent (`CLAUDE.md` is a gitignored local pointer)

The `skills/` subdirectory is the portable unit — pluck a `SKILL.md` into another project's `.ai/skills/` or `.claude/skills/`, or run `port-ai-skills` to copy the whole layer.

## Rules

- **Post-AI hashing only\*.** Every repo on this machine uses SHA-256 git history: new repos default to it, and a global pre-push hook (`scripts/require-sha256-push.sh`) refuses pushes from pre-AI hashing (SHA-1) repos to anything not known to be private — friction on purpose. Exempt: GitHub repos `gh` reports as PRIVATE (e.g. `<repo>-sha1-archive`) and local-filesystem remotes; if the visibility can't be checked (offline, gh not signed in) the push is refused. Upgrading: the old remote repo is renamed `<repo>-sha1-archive` (never deleted) and a new empty repo takes the original name; steps printed by the hook.
- **Post-quantum transport.** SSH to GitHub negotiates only `mlkem768x25519-sha256` (ML-KEM-768, FIPS 203, paired with X25519 — GitHub offers no ML-KEM-only method); a connection that can't fails instead of falling back. Check: `ssh -vT git@github.com 2>&1 | grep 'kex: algorithm'`. Login keys (ed25519) and signatures stay classical: GitHub and OpenSSH have no post-quantum option.
- **Minimal installs.** `setup.sh` installs only what this repo's own configs need (vim, fzf, ripgrep) and never overwrites an existing file — Omarchy owns the rest. No language toolchains or per-project tooling; each project brings its own.
- **Atomic docs.** Update `README.md` / `.ai/README.md` in the same commit as the thing they describe (`.ai/skills/software-engineering/SKILL.md` Documentation rules).
- **No volatile enumerations.** No counts or exhaustive lists of growing collections (e.g. the skill set) — they go stale silently.
- **Compressed skills.** `SKILL.md` files use separator-style inline lists, no prose padding; match the existing style.
- **No internet without permission** (`.ai/rules.md` rule 0 — the behavioral rules for any AI assistant, any project); secrets never enter the repo.
- **CLI-agnostic, PII-safe.** The portable layer is `.ai/` + `AGENTS.md`. Per-CLI harness dirs (`.claude/`, `.cursor/`, `.copilot/`, …) and the generated `CLAUDE.md` pointer are gitignored — they carry session data / credentials and must never be committed.
- IMPORTANT: this is a storage repo, not application code — most changes are single-file dotfile/`SKILL.md` tweaks. Don't add build systems, frameworks, or a test harness.

\* *Post-quantum in practice.* SHA-1 fell to ordinary computers in 2017 (the SHAttered collision); SHA-256 keeps ~128-bit security against known quantum attacks. Git hashes protect integrity — nothing here is encryption.

## Workflow

- **Approach.** Smallest change that works; match surrounding style. Describe the approach and ask before large or lossy changes; small dotfile tweaks act directly.
- **Commits.** `#type, what; what; what` — type ∈ `add`/`fix`/`doc`/`refactor`/`stabilize`/`edit`, clauses semicolon-separated. No Co-Authored-By trailer.
- **Testing.** Reason about shell/vim/markdown correctness by reading; functionally test scripts (e.g. `port-ai-skills.sh`) against throwaway temp dirs.

## Design Principles

Pluck-as-needed · tool-agnostic (the AI layer maps onto Claude Code / Cursor / Codex / Copilot) · idempotent (`setup.sh` and `port-ai-skills` re-run safely) · local-first and non-destructive (writes only where told; never overwrites existing files; self-port guards prevent surprises) · read-only reference for the outside world.

## Roadmap

Open items for the next session:

- 🔵 **Review and commit `manifest/`** — your first system-state snapshot, written by `system-manifest`. Agents never commit it for you.
- 🔵 **Port audit — `scripts/port-check.sh`, read-only.** Answers "has everything been ported on this machine?": for every file `setup.sh` installs (`.vimrc`, the `.bashrc` source line, `claude/` → `~/.claude/`, the `port-ai-skills` link, the `rules.md` import, the manifest link) report `ok` · `missing` · `drifted` (installed copy differs from the repo — `setup.sh` copies and never overwrites, so drift goes unnoticed) with the `diff` command to merge; plus what the configs need that the machine may lack (e.g. vim built without `+clipboard`, `wl-copy`/`wl-paste` on `PATH`). Never changes anything; exit codes for ok / gaps found. Found by: `.vimrc` was ported but had no clipboard config, and Arch's vim lacks `+clipboard` (fixed 2026-12-17 with a clipboard-provider block).
- 🔵 Same SHA-256 upgrade for the other local repos (this repo: done 2026-12-17, old remote kept as `configs-sha1-archive`); machine-specific follow-ups live in omarchy-assistant's gitignored `docs/local-roadmap.md`.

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
2. Appends one line to Omarchy's `~/.bashrc` sourcing this repo's `.bashrc` (`vf`/`vr`/`vg`) — edits to the repo file apply in the next shell; a line sourcing another clone's `configs/.bashrc` is repointed, not duplicated. Installs `.vimrc`, the Claude Code config (`claude/` → `~/.claude/`) and `ssh/config` (→ `~/.ssh/config`, mode 600) **only where absent**; a differing existing file is kept and listed at the end with the `diff` command to merge by hand. Links `port-ai-skills` into `~/.local/bin`.
3. Personal layer on omarchy-assistant: appends one `@<repo>/.ai/rules.md` import to `~/.claude/CLAUDE.md` (after omarchy-assistant's host-context import, so every Claude session gets these rules); links omarchy-assistant's manifest directory (`~/.local/state/omarchy-assistant/manifest`) to `manifest/` here so the machine's state is versioned privately.
4. Sets `init.defaultObjectFormat=sha256` and the global config-based pre-push hook `hook.post-ai-hashing` (runs alongside each repo's own hooks); sets the global git `user.email` to the GitHub noreply address (the Omarchy installer otherwise writes whatever address was typed at install); generates the local `CLAUDE.md` adapter.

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
