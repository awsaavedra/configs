# configs

## Project

Personal dotfiles, a fresh-machine bootstrap, and a portable AI-instruction layer for Linux/WSL2 (Debian/Ubuntu or Arch/Omarchy). Single user; cloned onto a new machine, the scripts apply everything locally — read-only reference for the outside world.

## Quickstart

```bash
git clone <this-repo> configs && cd configs
bash scripts/setup.sh                          # bootstrap a fresh Linux/WSL2 machine (idempotent)
cd /path/to/project && port-ai-skills           # optional: port AI skills + rules into the current repo (asks: writing, coding, or both?)
port-ai-skills --skills debug --config vim --tools fzf,fd /path/to/project   # …or pick only what you need
```

## Stack

Bash · Vim · Tmux · Markdown. Target: Linux/WSL2 — apt or pacman/Omarchy (Mac/Windows notes under [Reference](#reference)). No runtime, build graph, or dependencies — these are config files applied in place. `setup.sh` installs the surrounding toolchain: git, fzf, ripgrep, fd, bat, jq, docker, Python 3, SDKMAN (Java 17 + Kotlin), NVM/Node (skipped when node exists, e.g. Omarchy's mise), Claude Code.

## Commands

- Bootstrap: `bash scripts/setup.sh` — idempotent; `~/.setup-complete` stamp gates re-runs (delete it to re-run).
- Port into a project: `port-ai-skills [--lane writing|coding|both] [--skills V] [--config V] [--tools V] [--tool claude|ai|cursor] [--dry-run] [-q] [TARGET_DIR]` — run from inside the target (default `.`); setup.sh links it into `~/.local/bin` — one command, pick only what you need (`--list` shows options); see [Reference](#reference).
- Slim a VM image: `sudo bash scripts/vm-linux-script-minify.sh` — run as root inside the VM before export.
- Build / Test / Lint / Type-check: none — config repo. Validation is reading the file; lint non-trivial bash with `shellcheck`.

## Architecture

```
configs/
├── .ai/                       # portable, CLI-agnostic AI layer
│   ├── README.md              #   tool-agnostic structure template + skill catalog
│   ├── rules.md               #   behavioral rules for any AI assistant, any project
│   └── skills/                #   reusable SKILL.md clusters (losslessly compressed)
├── scripts/
│   ├── setup.sh               # idempotent fresh-machine bootstrap
│   ├── port-ai-skills.sh      # `port-ai-skills`: port skills / configs / CLI-tools into another project (selective; auto-detects AI tool)
│   ├── vm-linux-script-minify.sh  # zero/compress a VM image before export
│   └── requirements.txt       # Python packages installed by setup
├── claude/                    # Claude Code dotfile sources (settings + statusline) → ~/.claude/
├── .config/                   # XDG config, mirrored into ~/.config/
│   ├── tmux/                  #   TokyoNight Moon theme + rotating pane-color script
│   └── herdr/                 #   herdr keybindings (tmux-like terminal workspace manager for AI agents)
├── .bashrc / .bash_profile    # interactive + login shell — aliases, vf/vr, herdr wrapper, git-branch prompt, PATH
├── .vimrc                     # vim config
├── .tmux.conf                 # tmux config (prefix C-a, splits, Eisenhower layout)
├── AGENTS.md                  # session context for any AI agent (CLAUDE.md is a gitignored local pointer)
└── TODO-tools.md              # backlog of CLI tools to evaluate (not installed by the bootstrap)
```

The `skills/` subdirectory is the portable unit — pluck a `SKILL.md` into another project's `.ai/skills/` or `.claude/skills/`, or run `port-ai-skills` to copy the whole layer.

## Rules

- **Atomic docs.** Update `README.md` / `.ai/README.md` in the same commit as the thing they describe.
- **No volatile enumerations.** No counts or exhaustive lists of growing collections (e.g. the skill set) — they go stale silently.
- **Compressed skills.** `SKILL.md` files use separator-style inline lists, no prose padding; match the existing style.
- **No internet without permission** (`.ai/rules.md` rule 0); secrets never enter the repo.
- **CLI-agnostic, PII-safe.** The portable layer is `.ai/` + `AGENTS.md`. Per-CLI harness dirs (`.claude/`, `.cursor/`, `.copilot/`, …) and the generated `CLAUDE.md` pointer are gitignored — they carry session data / credentials and must never be committed.
- IMPORTANT: this is a storage repo, not application code — most changes are single-file dotfile/`SKILL.md` tweaks. Don't add build systems, frameworks, or a test harness.

## Workflow

- **Approach.** Smallest change that works; match surrounding style. Describe the approach and ask before large or lossy changes; small dotfile tweaks act directly.
- **Commits.** `#type, what; what; what` — type ∈ `add`/`fix`/`doc`/`refactor`/`stabilize`/`edit`, clauses semicolon-separated. No Co-Authored-By trailer.
- **Testing.** Reason about shell/vim/markdown correctness by reading; functionally test scripts (e.g. `port-ai-skills.sh`) against throwaway temp dirs.

## Design Principles

Pluck-as-needed · tool-agnostic (the AI layer maps onto Claude Code / Cursor / Codex / Copilot) · idempotent (`setup.sh` and `port-ai-skills` re-run safely) · local-first and non-destructive (writes only where told; stamp files and self-port guards prevent surprises) · read-only reference for the outside world.

## Out of scope

- Not a deployable product, library, or application code.
- Secrets — `claude/settings.json` carries theme/status-line only; live per-CLI dirs (`.claude/`, `.cursor/`, …) and `CLAUDE.md` are gitignored so session data never lands in git; never commit credentials.
- `.bashrc` / `.vimrc` / tmux config are personal — fork and adjust, not general-purpose defaults.
- `TODO-tools.md` is a backlog under evaluation, not an install manifest.

---

## Reference

### Setup details

`setup.sh` (idempotent):

1. `pacman -S --needed` (Arch/Omarchy; no `-Syu` — run `omarchy-update` first if it fails) or `apt install` — build toolchain, curl, git, vim, tmux, fzf, ripgrep, fd, bat, htop, jq, docker, python3 + pip, and a Java toolchain (hugo, maven, gradle).
2. `~/.local/bin` symlinks for `bat` and `fd` (Debian ships them as `batcat`/`fdfind`).
3. Adds the current user to the `docker` group.
4. Installs SDKMAN, then Java 17 and Kotlin via `sdk install`.
5. Installs Python packages from `requirements.txt` via `pip --user`, PEP 668 override, non-fatal (numpy/pandas/matplotlib, PyTorch, HuggingFace Transformers, LlamaIndex stack, Jupyter, Flask, pytest).
6. Copies dotfiles (`.bashrc`, `.bash_profile`, `.vimrc`, `.tmux.conf`, tmux theme, herdr keybindings, Claude Code config) into `$HOME`; a differing existing file is kept as `<file>.bak.<timestamp>`. Sets the global git `user.email` to the GitHub noreply address (the Omarchy installer otherwise writes whatever address was typed at install).

On Omarchy, `.bashrc` sources Omarchy's env-bootstrap + default rc (mise, starship, zoxide) first, so the repo's settings layer on top. `~/.tmux.conf` takes precedence over Omarchy's `~/.config/tmux/tmux.conf`.

`.bashrc` auto-runs `setup.sh` on first interactive login when `~/.setup-complete` is absent.

### Dotfiles

| File | Purpose |
|---|---|
| `.bashrc` | Interactive shell — history, aliases, `vf`/`vr` functions, `herdr` wrapper, SDKMAN, PATH |
| `.bash_profile` | Login shell — sources `.bashrc`, sets colored `user @ dir (git-branch)` prompt |
| `.config/herdr/config.toml` | herdr keybindings, ported from the tmux config (deployed to `~/.config/herdr/`) |
| `claude/settings.json` | Claude Code — dark theme, custom status line (deployed to `~/.claude/`) |
| `claude/statusline-command.sh` | Status line: `(git-branch) \| model \| ctx%` |

Key aliases/functions: `ll`/`la`/`l` (ls variants) · `vf` (fzf-pick a file, open in vim) · `vr <regex>` (ripgrep → fzf-select → open at the matched line).

### Porting (`port-ai-skills`)

One command to port **only what you need** into another project — skills, dotfile configs, and a CLI-tool installer (a how-to sits at the top of the script). `cd` into the target and run `port-ai-skills` (target defaults to the current dir; setup.sh symlinks `scripts/port-ai-skills.sh` into `~/.local/bin`, already on `PATH` via `.bashrc`). Run `port-ai-skills --list` to see what's available. With no category flag it asks one question — *Is this repository for writing, coding, or both?* — as a 3-option menu (↑/↓ or j/k + Enter, or 1/2/3): `writing` → Writing + Both lane skills, `coding` → Software + Both, `both` → every skill (lanes read from the [`.ai/README.md`](.ai/README.md) catalog). `--lane writing|coding|both` answers it non-interactively; with no TTY and no flag it ports every skill. Every skills port also copies the `.ai/` context docs — `README.md` (catalog), `readme-template.md`, `rules.md` — into the target's `.ai/` (`roadmap.md` stays; it's this repo's backlog). Skills + the `rules.md` wiring land per the target's auto-detected AI tool:

| Target has | Skills land in | Rules land in |
|---|---|---|
| `.claude/` | `.claude/skills/` | managed block in `CLAUDE.md` |
| `.cursor/` | `.ai/skills/` | `.cursor/rules/configs.mdc` |
| `AGENTS.md` or `.ai/` | `.ai/skills/` | managed block in `AGENTS.md` |
| none of the above | `.ai/skills/` | managed block in `AGENTS.md` |

Categories combine freely; each value is `all` or a comma list:

- `--skills debug,security` — selected skill clusters (plus `rules.md` unless `--no-rules`).
- `--config vim,tmux,herdr,bash` — dotfiles copied into the target at the same relative paths.
- `--tools fzf,ripgrep,fd,bat,jq,…` — generates `scripts/install-tools.sh` in the target (pacman + apt + brew, with the Debian `batcat`/`fdfind` shims).

Idempotent — re-run to re-sync; identical files are skipped (`unchanged`) and the rules block is never duplicated. A target file that differs from the configs version (local edit or upstream change) triggers a warning and a choice: back up to `<file>.bak.<timestamp>` + update, force update, skip, or view the diff (uppercase = all remaining); `--backup` / `--force` preset it, and with no TTY it's kept with a warning — never silently overwritten. Other flags: `--tool` forces a layout, `--dry-run` previews, `-q` quiets. Exit codes: 0 ok · 1 usage · 2 target missing · 3 source missing.

### Tmux

Config: `.tmux.conf` + `.config/tmux/`. **Prefix:** `C-a` (remapped from `C-b`).

| Binding | Action |
|---|---|
| `C-a \|` | Split horizontal |
| `C-a -` | Split vertical |
| `C-a r` | Reload config |
| `C-a T` | Rename pane label |
| `C-a E` | Open Eisenhower Matrix layout |
| `C-h/j/k/l` | Navigate panes (no prefix) |

**Theme:** TokyoNight Moon (`.config/tmux/themes/tokyonight_moon.tmux`). **Pane colors:** `.config/tmux/pane-color.sh` assigns a rotating dark hue per pane ID (Eisenhower windows manage their own). **Eisenhower Matrix** (`C-a E`): a 2×2 tiled window — Do (green), Decide (blue), Delegate (rose), Delete (grey).

### herdr

[herdr](https://viniciusrocha.com/posts/herdr-cheat-sheet/) is a tmux-like terminal workspace manager built for AI coding agents (`workspace ≈ tmux session`, `tab ≈ tmux window`, `pane ≈ tmux pane`). Fully independent of tmux — it never touches `~/.config/tmux/`; to go back, just run `tmux`. Config: `.config/herdr/config.toml` (only the keybindings are ported from the tmux setup; the pane-color hooks, status bar, and Eisenhower layout are intentionally left out). Validate with `herdr config check`; apply to a running server with `herdr server reload-config`.

**Monolithic by default.** The `herdr()` wrapper in `.bashrc` launches a bare `herdr` with `--no-session`, so closing the terminal tears down every local pane/agent instead of leaving a persistent background server. Explicit subcommands and flags (`session`/`server`/`status`/`--remote`/`--session`) pass through unchanged; use `command herdr` to opt into the persistent server for one launch.

**Prefix:** `ctrl+a` (same as tmux). In-app help: `prefix+?`.

| Binding | Action | tmux origin |
|---|---|---|
| `ctrl+h/j/k/l` | Focus pane left/down/up/right (no prefix) | `bind -n C-h/j/k/l` |
| `prefix+\|` | Split side-by-side | `bind \| split -h` |
| `prefix+-` | Split stacked | `bind - split -v` |
| `prefix+x` | Close pane | `bind x kill-pane` |
| `alt+left/right` | Prev / next tab | `M-Left` / `M-Right` |
| `alt+1`…`alt+9` | Jump to tab N | `M-1`…`M-9` |
| `prefix+shift+c` | New workspace | `bind C new-session` |
| `alt+up/down` | Prev / next workspace | `M-Up` / `M-Down` |

Where a tmux key collided with a herdr built-in, herdr's default was kept — notably `prefix+shift+r` reloads config (herdr's `prefix+q` = detach) and `prefix+r` = resize mode. Not ported (no herdr equivalent): vi copy-mode, swap-window, the Eisenhower layout, the secondary `C-Space` prefix.

### Vim

`.vimrc` — symlinked to `~/.vimrc` by `setup.sh`.

### IntelliJ

| Shortcut | Action |
|---|---|
| `Shift+Shift` | Search everywhere |
| `Shift+Cmd+A` | Find action |
| `Cmd+E` | Recent files |
| `Cmd+G` | Toggle through word instances |
| `Ctrl+Cmd+G` | Select all instances in file |
| `Alt+Shift+click` | Multi-cursor |
| `Cmd+Alt+L` | Format file |
| `Shift+Cmd+Enter` | Auto-complete statement |
| `Cmd+K` | Commit |
| `Cmd+[` / `Cmd+]` | Navigate back/forward |
| `F1` | Hover docs |
| `Alt+Enter` | Quick fix / generate test |

Notable features: distraction-free mode, dependency analysis, zero-latency typing.

### Mac

Quick setup checklist: [iTerm2](https://iterm2.com/) · [Oh My Zsh](https://ohmyz.sh/) · [Rectangle](https://rectangleapp.com/) (window management) · [Homebrew](https://brew.sh/) · vim.

### Windows

Not a primary dev machine. **VS Code** with language extensions, vim keybindings, Markdown, Docker, and Python/data-science plugins (consider Cursor). **WSL2** for Linux tooling, integrated with VS Code remote. VirtualBox VMs for heavier isolation.

### TODO-tools

[`TODO-tools.md`](TODO-tools.md) — curated checklist of CLI tools to evaluate (terminal, git, k8s, IaC, and more). Candidates, not commitments; nothing there is installed by the bootstrap.
