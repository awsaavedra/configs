#!/usr/bin/env bash
#
# require-sha256-push — global git pre-push hook: refuse to push from a repo
# still on pre-AI hashing (SHA-1). Wired by setup.sh as a config-based hook
# (hook.post-ai-hashing.*), so it runs alongside each repo's own hooks.
# Friction on purpose: upgrade the repo to SHA-256, don't bypass it.
# Exit: 0 SHA-256 repo · 1 push refused.
#
set -euo pipefail

format="$(git rev-parse --show-object-format)"
[ "$format" = sha256 ] && exit 0

cat >&2 <<EOF
push refused: this repo uses pre-AI hashing ($format).
Post-AI hashing (SHA-256) is required on this machine. To upgrade:
  1. on the remote, rename the old repo to <repo>-sha1-archive (never delete),
     then create a new, empty repo with the original name
  2. git init --object-format=sha256 <new-dir>
     git fast-export --all --signed-tags=strip | git -C <new-dir> fast-import
  3. point the new repo at the remote and push
Rationale: configs README, Rules.
EOF
exit 1
