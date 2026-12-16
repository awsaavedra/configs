# AGENTS.md

Session context for any AI agent (Claude Code, Cursor, Copilot, Codex, …) working in this repo. `CLAUDE.md` is a thin pointer to this file so Claude Code loads it too.

## What this repo is

Personal configuration on an Omarchy machine — shell/vim add-ons, Claude Code settings, portable AI rules + skills, the machine's private system manifest, and a minimal add-on bootstrap. The OS-level agent layer is the separate public repo omarchy-assistant. Not a deployable product, not application code, not a library imported by other projects.

## Read first

[README.md](README.md) is the single home for this repo's knowledge — don't restate it here:

- **Rules** and **Workflow** — minimal installs, atomic docs, no volatile enumerations, compressed skills, PII-safe gitignore, commit format, testing.
- **Architecture** — what each file is. **Setup details** — what `setup.sh` does. **Porting** — `port-ai-skills`.
- `.ai/rules.md` — behavioral rules for any AI assistant, any project.

## Agent notes

- "Port … into my project" resolves to `port-ai-skills` (`scripts/port-ai-skills.sh`), run from the target repo.
- System-level changes on this machine follow omarchy-assistant's host context (loaded globally) — `ai-snapshot` first. `manifest/` is generated: never hand-edit; never commit it for the user.
- The README **Workflow** commit format overrides any tool default, attribution trailers included.
