#!/usr/bin/env bash
#
# require-sha256-push — global git pre-push hook: refuse to push pre-AI hashing
# (SHA-1) history anywhere it could be public. Wired by setup.sh as a
# config-based hook (hook.post-ai-hashing.*), so it runs alongside each repo's
# own hooks. Git passes the remote name ($1) and URL ($2).
#
# Allowed: SHA-256 repos, always. SHA-1 repos only to a private destination:
# a GitHub repo `gh` reports as PRIVATE (e.g. a <repo>-sha1-archive), or a
# remote on the local filesystem. Anything else, or a visibility that can't be
# checked (offline, gh missing or not signed in), is refused: fail closed.
# Friction on purpose: upgrade the repo to SHA-256, don't bypass it.
# Exit: 0 allowed · 1 push refused.
#
set -euo pipefail

format="$(git rev-parse --show-object-format)"
[ "$format" = sha256 ] && exit 0

url="${2:-}"

# owner/repo of a GitHub URL (scp-like, ssh:// or https://), else empty.
github_slug() {
    local u="$1" path=""
    case "$u" in
        git@github.com:*)                path="${u#git@github.com:}" ;;
        ssh://git@github.com/*)          path="${u#ssh://git@github.com/}" ;;
        https://github.com/*)            path="${u#https://github.com/}" ;;
        *) return 0 ;;
    esac
    path="${path%.git}"
    path="${path%/}"
    [[ "$path" =~ ^[A-Za-z0-9_.-]+/[A-Za-z0-9_.-]+$ ]] && printf '%s' "$path"
    return 0
}

reason=""
case "$url" in
    /*|file://*|./*|../*)
        echo "require-sha256-push: SHA-1 push allowed to a local remote ($url)." >&2
        exit 0
        ;;
esac

slug="$(github_slug "$url")"
if [ -n "$slug" ]; then
    if visibility="$(gh repo view "$slug" --json visibility -q .visibility 2>/dev/null)"; then
        if [ "$visibility" = PRIVATE ]; then
            echo "require-sha256-push: SHA-1 push allowed to private repo $slug." >&2
            exit 0
        fi
        reason="$slug is ${visibility:-of unknown visibility}"
    else
        reason="could not check $slug's visibility with gh (offline, or gh missing / not signed in)"
    fi
else
    reason="not a GitHub or local remote ($url); its visibility can't be checked"
fi

cat >&2 <<EOF
push refused: this repo uses pre-AI hashing ($format), and the destination
isn't known to be private: $reason.
SHA-1 history may only go to private repos (e.g. <repo>-sha1-archive).
Post-AI hashing (SHA-256) is required for anything else. To upgrade:
  1. on the remote, rename the old repo to <repo>-sha1-archive (never delete),
     then create a new, empty repo with the original name
  2. git init --object-format=sha256 <new-dir>
     git fast-export --all --signed-tags=strip | git -C <new-dir> fast-import
  3. point the new repo at the remote and push
Rationale: configs README, Rules.
EOF
exit 1
