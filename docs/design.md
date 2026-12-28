# Design

This document explains how configs is built and why. The README lists each principle in one line. This is the long form.

## Scope

configs is personal Linux and UNIX configuration. It is not tied to one project repository. The AI rules and skills port into other repositories.

Omarchy is one host this machine uses. It is not the scope of the repository. On Omarchy, `setup.sh` installs the personal add-on, and Omarchy keeps the desktop, shell, and theme defaults.

## Principles

- **Pluck as needed.** A machine takes the files it needs. Nothing here requires the whole tree.
- **Tool-agnostic.** The AI layer maps onto Claude Code, Cursor, Codex, and Copilot. Harness-specific directories stay local and untracked.
- **Idempotent.** `setup.sh` and `port-ai-skills` can run again. A second run does not duplicate work.
- **Local-first and non-destructive.** The scripts write only where they are told. They never overwrite an existing file. A conflict is kept and reported.
- **Read-only for outsiders.** Other people may read this repository. They do not get write access through it.
- **Minimal installs.** On Omarchy, `setup.sh` installs only vim, fzf, and ripgrep, which these configs need. Each project brings its own toolchain.

## Homes

The README is the index. Setup steps stay in the README Reference section. Porting stays there too. Compatibility lives in [`support.md`](support.md). Open work lives in [`roadmap.md`](roadmap.md). Skill-suite gaps live in [`.ai/roadmap.md`](../.ai/roadmap.md).
