# Roadmap

This is the project roadmap. The README points here. Skill-suite gaps stay in [`.ai/roadmap.md`](../.ai/roadmap.md). Personal machine follow-ups that belong to omarchy-assistant stay in that repository's gitignored `docs/local-roadmap.md`.

## Scope

Recorded on 2026-12-28. configs is personal Linux and UNIX configuration, and the AI rules and skills port into other repositories. Omarchy is named only where a piece depends on it: this machine's bootstrap, Omarchy's ownership of desktop defaults, and the omarchy-assistant layer.

## Next

- Review and commit `manifest/`. It is this machine's first system-state snapshot, written by `system-manifest`. Agents never commit it.
- Port audit, as a read-only `scripts/port-check.sh`. For every file `setup.sh` installs, report whether it is present, missing, or drifted, and print the `diff` command to merge. Also report machine gaps the configs depend on, such as vim built without `+clipboard` or `wl-copy` and `wl-paste` missing from `PATH`. The script changes nothing. This gap was found on 2026-12-17, when `.vimrc` had been ported without clipboard support and Arch vim lacked `+clipboard`.
- SHA-256 upgrade for the other local repositories. This repository finished that upgrade on 2026-12-17. The old remote remains `configs-sha1-archive`.
