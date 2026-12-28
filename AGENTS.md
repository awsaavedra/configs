# AGENTS.md

Session context for any AI agent (Claude Code, Cursor, Copilot, Codex, …) working in this repo. `CLAUDE.md` is a thin pointer to this file so Claude Code loads it too.

## What this repo is

The purpose of this repo is the Project sentence in [README.md](README.md). On an Omarchy machine, `setup.sh` installs the personal add-on, and omarchy-assistant supplies the OS-level agent layer.

## Read first

[README.md](README.md) is the index for this repo's knowledge. Don't restate it here.

- **Rules** and **Workflow** live in the README.
- **Design**, **support**, and the project **roadmap** live in `docs/`.
- **Architecture** is the README list. **Setup details** and **Porting** stay in the README Reference section.
- Skill-suite gaps live in [`.ai/roadmap.md`](.ai/roadmap.md).
- `.ai/rules.md` holds the behavioral rules for any AI assistant, any project.

## Agent notes

- "Port … into my project" resolves to `port-ai-skills` (`scripts/port-ai-skills.sh`), run from the target repo.
- System-level changes on this machine follow omarchy-assistant's host context (loaded globally) — `ai-snapshot` first. `manifest/` is generated: never hand-edit; never commit it for the user.
- The README **Workflow** commit format overrides any tool default, attribution trailers included.
