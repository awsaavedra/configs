# AGENTS.md

Session context for any AI agent (Claude Code, Cursor, Copilot, Codex, …) working in this repo. `CLAUDE.md` is a thin pointer to this file so Claude Code loads it too.

## What this repo is

Operating-system and AI configuration for Omarchy — the agent system layer (`.ai/system/`, snapshot guard, manifest), portable AI rules + skills, and a minimal add-on bootstrap. Not a deployable product, not application code, not a library imported by other projects.

## Read first

[README.md](README.md) is the single home for this repo's knowledge — don't restate it here:

- **Rules** and **Workflow** — minimal installs, atomic docs, no volatile enumerations, compressed skills, PII-safe gitignore, commit format, testing.
- **Architecture** — what each file is. **Setup details** — what `setup.sh` does. **Porting** — `port-ai-skills`.
- `.ai/rules.md` — behavioral rules for any AI assistant, any project.

## Agent notes

- "Port … into my project" resolves to `port-ai-skills` (`scripts/port-ai-skills.sh`), run from the target repo.
- System-level changes on this machine (packages, `/etc`, services, bootloader) follow [`.ai/system/AGENTS.md`](.ai/system/AGENTS.md) — snapshot first.
- The README **Workflow** commit format overrides any tool default, attribution trailers included.
