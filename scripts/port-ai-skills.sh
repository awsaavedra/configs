#!/usr/bin/env bash
#
# HOW TO port into a target repository
#   1. cd into the target repo and run:   port-ai-skills
#      (setup.sh links it into ~/.local/bin, which .bashrc puts on PATH; or run
#      bash /path/to/configs/scripts/port-ai-skills.sh [TARGET_DIR], default: .)
#   2. Answer the one question — "Is this repository for writing, coding, or
#      both?" — with ↑/↓ (or j/k) + Enter, or press 1/2/3.
#        writing -> Writing + Both lane skills
#        coding  -> Software + Both lane skills
#        both    -> every skill
#      (lanes come from the catalog in .ai/README.md) + rules.md, laid out for
#      the target's AI tool (auto-detected). The .ai/ context docs (README.md,
#      readme-template.md, rules.md) are copied into the target's .ai/ too.
#   3. Re-run any time to re-sync — identical files are skipped. If a target
#      file differs (you edited it, or configs changed) you get a warning and
#      choose: back up to .bak + update, force update, skip, or view the diff.
#      Preset with --backup / --force. Preview first with --dry-run.
#   Scripted / no TTY: pass --lane writing|coding|both (no TTY and no flag =
#   every skill). Exact picks: --skills / --config / --tools (see --help).
#
# port-ai-skills.sh — Port selected pieces of this configs repo into another project with
# one command. Pick only what you need:
#
#   skills  — AI skill clusters from .ai/skills/  (+ behavioral rules.md)
#   config  — dotfiles (vim / tmux / bash)
#   tools   — a generated scripts/install-tools.sh for the CLI tools you choose
#
# With no category flag it asks the lane question (TTY) and ports that lane's
# skills + rules (auto-detecting the target's AI tool: .claude / .cursor / .ai).
# Idempotent: re-running re-syncs and reports
# created / updated / unchanged. Writes only inside TARGET.
#
set -euo pipefail

# readlink -f: resolve the ~/.local/bin/port-ai-skills symlink back to this repo.
SCRIPT_DIR="$(cd "$(dirname "$(readlink -f "${BASH_SOURCE[0]}")")" && pwd -P)"
REPO_DIR="$(cd "$SCRIPT_DIR/.." && pwd -P)"
SKILLS_SRC="$REPO_DIR/.ai/skills"
RULES_SRC="$REPO_DIR/.ai/rules.md"
CATALOG="$REPO_DIR/.ai/README.md"
# .ai/ context docs ported alongside skills into TARGET/.ai/ (rules.md unless
# --no-rules). roadmap.md stays: it is this repo's own backlog.
AI_DOCS="README.md readme-template.md"

BEGIN_MARK="<!-- BEGIN configs:rules -->"
END_MARK="<!-- END configs:rules -->"
NOTE_MARK="<!-- Managed by configs/scripts/port-ai-skills.sh — content between these markers is regenerated on each port. -->"

TARGET=""
TOOL=""              # empty => auto-detect (skills/rules only)
DRY_RUN=0
QUIET=0
DO_LIST=0
DO_RULES=1
EXPLICIT_CATEGORY=0
LANE=""              # writing|coding|both — resolves to a skill list via CATALOG

SEL_SKILLS=""        # "all" or comma list of cluster names
SEL_CONFIG=""        # "all" or comma list of config names
SEL_TOOLS=""         # "all" or comma list of tool names

CREATED=0
UPDATED=0
UNCHANGED=0
SKIPPED=0
CONFLICTS=0         # target files differing from the configs version
CONFLICT_MODE=""     # backup|force|skip — preset by --backup/--force, else ask
ACTION=""
TS="$(date +%Y%m%d-%H%M%S)"

# ---- catalogs --------------------------------------------------------------

CONFIG_ALL="vim tmux herdr bash"
# config name -> repo-relative source paths (one per line)
config_paths() {
    case "$1" in
        vim)   printf '%s\n' ".vimrc" ;;
        tmux)  printf '%s\n' ".tmux.conf" ".config/tmux/themes/tokyonight_moon.tmux" ".config/tmux/pane-color.sh" ;;
        herdr) printf '%s\n' ".config/herdr/config.toml" ;;
        bash)  printf '%s\n' ".bashrc" ".bash_profile" ;;
        *)     return 1 ;;
    esac
}

TOOLS_ALL="fzf ripgrep fd bat jq tree htop tmux vim git curl"
# tool name -> "apt_pkg brew_pkg pacman_pkg"
tool_pkgs() {
    case "$1" in
        fzf)        echo "fzf fzf fzf" ;;
        ripgrep|rg) echo "ripgrep ripgrep ripgrep" ;;
        fd|fd-find) echo "fd-find fd fd" ;;
        bat)        echo "bat bat bat" ;;
        jq)         echo "jq jq jq" ;;
        tree)       echo "tree tree tree" ;;
        htop)       echo "htop htop htop" ;;
        tmux)       echo "tmux tmux tmux" ;;
        vim)        echo "vim vim vim" ;;
        git)        echo "git git git" ;;
        curl)       echo "curl curl curl" ;;
        *)          return 1 ;;
    esac
}

usage() {
    cat <<'EOF'
Usage: port-ai-skills [OPTIONS] [TARGET_DIR]

Port selected parts of this configs repo into TARGET_DIR (default: current dir). With no category flag,
asks "Is this repository for writing, coding, or both?" (3-option menu) and ports
that lane's skills + rules.md, mapping to the AI tool detected in TARGET_DIR.
Without a TTY it skips the question and ports all skills.

Lane (skills by catalog lane in .ai/README.md; replaces --skills):
  --lane writing   Writing + Both lanes.
  --lane coding    Software + Both lanes.
  --lane both      Every skill.

Categories (combine freely; value is `all` or a comma list):
  --skills VALUE   AI skill clusters into the target's skills dir (+ rules).
  --config VALUE   Dotfiles: vim, tmux, herdr, bash.
  --tools  VALUE   Generate scripts/install-tools.sh for: fzf, ripgrep, fd, bat,
                   jq, tree, htop, tmux, vim, git, curl.
  --no-rules       Skip rules.md (.ai/rules.md + context-file wiring).

With any skills port, .ai/README.md + readme-template.md (+ rules.md) are
copied into TARGET/.ai/ for agent/human context.

Other:
  --tool claude|ai|cursor   Force AI layout for skills/rules (skip auto-detect).
  --list                    List available skills / config / tools and exit.
  --dry-run                 Print what would change; write nothing.
  --backup                  Target file differs from configs: save it as
                            <file>.bak.<timestamp>, then update.
  --force                   Target file differs: overwrite, no backup.
                            (Neither: asks per file on a TTY — b/f/s/d,
                            B/F/S for all; no TTY: keeps it + warns.)
  -q, --quiet               Print errors only.
  -h, --help                Show this help.

Detection for skills/rules (target contents -> layout):
  .claude/        -> .claude/skills/  + rules block in CLAUDE.md
  .cursor/        -> .ai/skills/      + .cursor/rules/configs.mdc
  AGENTS.md/.ai/  -> .ai/skills/      + rules block in AGENTS.md
  (none)          -> .ai/skills/      + rules block in AGENTS.md

Examples:
  port-ai-skills                               # current dir; asks the lane question
  port-ai-skills ../proj                       # explicit target
  port-ai-skills --lane coding                 # coding lane, no prompt
  port-ai-skills --skills debug,security       # two clusters only
  port-ai-skills --config vim,tmux --tools fzf,fd,bat
  port-ai-skills --list

Exit codes: 0 ok · 1 usage · 2 target missing · 3 source missing
EOF
}

err() { printf 'port: %s\n' "$1" >&2; }

log() {
    [ "$QUIET" -eq 1 ] && return 0
    printf '%s\n' "$1"
}

in_list() { case ",$2," in *",$1,"*) return 0 ;; esac; return 1; }

detect_tool() {
    local t="$1"
    if [ -d "$t/.claude" ]; then
        printf 'claude\n'
    elif [ -d "$t/.cursor" ]; then
        printf 'cursor\n'
    elif [ -f "$t/AGENTS.md" ] || [ -d "$t/.ai" ]; then
        printf 'ai\n'
    else
        printf 'none\n'
    fi
}

# resolve_conflict DST — DST differs from the configs version (a local edit or
# an upstream update; indistinguishable). Sets ACTION: backup | force | skip |
# ask (dry run, undecided). Flags preset CONFLICT_MODE; B/F/S set it for the rest.
resolve_conflict() {
    local src="$1" dst="$2" rel="${2#"$TARGET"/}" key
    if [ -n "$CONFLICT_MODE" ]; then ACTION="$CONFLICT_MODE"; return 0; fi
    if [ "$DRY_RUN" -eq 1 ]; then ACTION=ask; return 0; fi
    if ! { [ -t 0 ] && [ -r /dev/tty ]; }; then
        ACTION=skip
        err "warning: $rel differs from the configs version — kept (re-run with --backup or --force to update)"
        return 0
    fi
    printf '\n\033[33m! warning: %s differs from the configs version (local edit or upstream update).\033[0m\n' "$rel" >/dev/tty
    while :; do
        printf '  [b] back up to .bak.%s + update  [f] force update (no backup)  [s] skip  [d] show diff\n  (B / F / S = same for all remaining) > ' "$TS" >/dev/tty
        IFS= read -rsn1 key </dev/tty || key=s
        printf '%s\n' "$key" >/dev/tty
        case "$key" in
            b) ACTION=backup; return 0 ;;
            f) ACTION=force;  return 0 ;;
            s) ACTION=skip;   return 0 ;;
            B) CONFLICT_MODE=backup; ACTION=backup; return 0 ;;
            F) CONFLICT_MODE=force;  ACTION=force;  return 0 ;;
            S) CONFLICT_MODE=skip;   ACTION=skip;   return 0 ;;
            d) diff -u --label "target: $rel" --label "configs: $rel" "$dst" "$src" >/dev/tty || true ;;
        esac
    done
}

# sync_file SRC DST [MANAGED] — copy SRC to DST unless byte-identical; tally and
# report. A differing DST goes through resolve_conflict unless MANAGED=1 (content
# regenerated by design, e.g. the rules block — text outside it is preserved).
sync_file() {
    local src="$1" dst="$2" managed="${3:-0}" status note="" shown
    ACTION=""
    if [ ! -e "$dst" ]; then
        status=created
    elif cmp -s "$src" "$dst"; then
        status=unchanged
    else
        status=updated
        if [ "$managed" -eq 0 ]; then
            CONFLICTS=$((CONFLICTS + 1))
            resolve_conflict "$src" "$dst"
            case "$ACTION" in
                skip)   status=skipped ;;
                ask)    status=conflict; note="  (differs — you'll be asked: backup / force / skip)" ;;
                backup) note="  (backup: ${dst##*/}.bak.$TS)" ;;
            esac
        fi
    fi

    case "$status" in
        created)   CREATED=$((CREATED + 1)) ;;
        updated)   UPDATED=$((UPDATED + 1)) ;;
        unchanged) UNCHANGED=$((UNCHANGED + 1)) ;;
        skipped)   SKIPPED=$((SKIPPED + 1)) ;;
    esac

    if [ "$DRY_RUN" -eq 0 ] && { [ "$status" = created ] || [ "$status" = updated ]; }; then
        mkdir -p "$(dirname "$dst")"
        if [ "$ACTION" = backup ]; then cp -p "$dst" "$dst.bak.$TS"; fi
        cp "$src" "$dst"
    fi

    [ "$QUIET" -eq 1 ] && return 0
    shown="$status"
    if [ "$DRY_RUN" -eq 1 ]; then
        case "$status" in
            created|updated) shown="would ${status%d}" ;;
            skipped)         shown="would skip" ;;
        esac
    fi
    printf '  %-12s %s%s\n' "$shown" "${dst#"$TARGET"/}" "$note"
}

copy_skills() {
    local dest="$1" want="$2" skill_dir name src w
    if [ "$want" != all ]; then
        for w in ${want//,/ }; do
            [ -f "$SKILLS_SRC/$w/SKILL.md" ] || err "unknown skill: $w (see --list)"
        done
    fi
    for skill_dir in "$SKILLS_SRC"/*/; do
        name="$(basename "$skill_dir")"
        src="$skill_dir/SKILL.md"
        [ -f "$src" ] || continue
        if [ "$want" != all ] && ! in_list "$name" "$want"; then
            continue
        fi
        sync_file "$src" "$dest/$name/SKILL.md"
    done
}

# wire_rules CTX — write rules.md into a managed block inside CTX, replacing any
# prior block so re-runs do not accumulate copies.
wire_rules() {
    local ctx="$1" pre="$TMP_DIR/pre" new="$TMP_DIR/new"

    if [ -f "$ctx" ]; then
        awk -v b="$BEGIN_MARK" -v e="$END_MARK" '
            $0 == b { inblock = 1; next }
            inblock && $0 == e { inblock = 0; next }
            !inblock { print }
        ' "$ctx" \
        | awk 'NF { last = NR } { line[NR] = $0 } END { for (i = 1; i <= last; i++) print line[i] }' \
        > "$pre"
    else
        : > "$pre"
    fi

    {
        if [ -s "$pre" ]; then
            cat "$pre"
            printf '\n'
        fi
        printf '%s\n%s\n' "$BEGIN_MARK" "$NOTE_MARK"
        cat "$RULES_SRC"
        [ -z "$(tail -c1 "$RULES_SRC")" ] || printf '\n'
        printf '%s\n' "$END_MARK"
    } > "$new"

    sync_file "$new" "$ctx" 1
}

port_config() {
    local want="$1" names name p
    if [ "$want" = all ]; then names="$CONFIG_ALL"; else names="${want//,/ }"; fi
    for name in $names; do
        if ! config_paths "$name" >/dev/null 2>&1; then
            err "unknown config: $name (have: $CONFIG_ALL)"; continue
        fi
        while IFS= read -r p; do
            [ -f "$REPO_DIR/$p" ] || { err "missing source: $p"; continue; }
            sync_file "$REPO_DIR/$p" "$TARGET/$p"
        done < <(config_paths "$name")
    done
}

port_tools() {
    local want="$1" names name pair apt brew pac rest apt_list="" brew_list="" pac_list=""
    if [ "$want" = all ]; then names="$TOOLS_ALL"; else names="${want//,/ }"; fi
    for name in $names; do
        if ! pair="$(tool_pkgs "$name")"; then
            err "unknown tool: $name (have: $TOOLS_ALL)"; continue
        fi
        apt="${pair%% *}"; rest="${pair#* }"; brew="${rest%% *}"; pac="${rest##* }"
        apt_list+="$apt "; brew_list+="$brew "; pac_list+="$pac "
    done
    [ -n "$apt_list" ] || { err "no valid tools selected"; return; }

    local out="$TARGET/scripts/install-tools.sh" tmp="$TMP_DIR/install-tools.sh"
    cat > "$tmp" <<EOF
#!/usr/bin/env bash
# install-tools.sh — generated by configs/scripts/port-ai-skills.sh
# Installs the CLI tools selected when this project was ported. Idempotent.
set -euo pipefail

APT_PKGS=(${apt_list})
BREW_PKGS=(${brew_list})
PACMAN_PKGS=(${pac_list})

if command -v pacman >/dev/null 2>&1; then
    sudo pacman -S --needed --noconfirm "\${PACMAN_PKGS[@]}"
elif command -v apt >/dev/null 2>&1; then
    sudo apt update && sudo apt install -y "\${APT_PKGS[@]}"
elif command -v brew >/dev/null 2>&1; then
    brew install "\${BREW_PKGS[@]}"
else
    echo "No pacman, apt or brew found. Install manually: \${APT_PKGS[*]}" >&2
    exit 1
fi

# Debian/Ubuntu ship bat as 'batcat' and fd as 'fdfind' — add ~/.local/bin shims.
mkdir -p "\$HOME/.local/bin"
if command -v batcat >/dev/null 2>&1 && ! command -v bat >/dev/null 2>&1; then
    ln -sf "\$(command -v batcat)" "\$HOME/.local/bin/bat"
fi
if command -v fdfind >/dev/null 2>&1 && ! command -v fd >/dev/null 2>&1; then
    ln -sf "\$(command -v fdfind)" "\$HOME/.local/bin/fd"
fi
echo "Tools installed: \${APT_PKGS[*]}"
EOF
    sync_file "$tmp" "$out"
    if [ "$DRY_RUN" -eq 0 ] && [ -f "$out" ]; then chmod +x "$out"; fi
}

# lane_skills HEADING — skill names listed under "### HEADING" in CATALOG.
lane_skills() {
    awk -v h="### $1" '$0 == h { on = 1; next } /^### / { on = 0 } on' "$CATALOG" \
    | grep -o 'skills/[^/]*/SKILL.md' | cut -d/ -f2
}

# resolve_lane LANE — print the comma list of skills for a lane.
resolve_lane() {
    local names
    case "$1" in
        writing) names="$(lane_skills Writing; lane_skills Both)" ;;
        coding)  names="$(lane_skills Software; lane_skills Both)" ;;
        both)    printf 'all\n'; return 0 ;;
        *)       return 1 ;;
    esac
    [ -n "$names" ] || return 1
    printf '%s\n' "$names" | paste -sd, -
}

# choose_lane — 3-option terminal menu on /dev/tty; sets LANE.
choose_lane() {
    local tty=/dev/tty i=0 j key rest
    local -a keys=(writing coding both)
    local -a labels=(
        "Writing  — Writing + Both lane skills"
        "Coding   — Software + Both lane skills"
        "Both     — every skill"
    )
    trap 'printf "\033[?25h" >/dev/tty; exit 130' INT
    printf '\nIs this repository for writing, coding, or both?\n' >"$tty"
    printf '  (↑/↓ or j/k, Enter to select · 1/2/3 to pick)\n' >"$tty"
    printf '\033[?25l' >"$tty"
    while :; do
        for j in 0 1 2; do
            if [ "$j" -eq "$i" ]; then
                printf '\033[2K  \033[1;36m> %d. %s\033[0m\n' "$((j + 1))" "${labels[$j]}" >"$tty"
            else
                printf '\033[2K    %d. %s\n' "$((j + 1))" "${labels[$j]}" >"$tty"
            fi
        done
        IFS= read -rsn1 key <"$tty" || key=""
        case "$key" in
            $'\e')
                rest=""
                IFS= read -rsn2 -t 0.1 rest <"$tty" || true
                case "$rest" in
                    '[A') i=$(( (i + 2) % 3 )) ;;
                    '[B') i=$(( (i + 1) % 3 )) ;;
                esac ;;
            k) i=$(( (i + 2) % 3 )) ;;
            j) i=$(( (i + 1) % 3 )) ;;
            1|2|3) i=$((key - 1)); break ;;
            '') break ;;
        esac
        printf '\033[3A' >"$tty"
    done
    if [ "$key" != "" ]; then   # number key: redraw once to show the pick
        printf '\033[3A' >"$tty"
        for j in 0 1 2; do
            if [ "$j" -eq "$i" ]; then
                printf '\033[2K  \033[1;36m> %d. %s\033[0m\n' "$((j + 1))" "${labels[$j]}" >"$tty"
            else
                printf '\033[2K    %d. %s\n' "$((j + 1))" "${labels[$j]}" >"$tty"
            fi
        done
    fi
    printf '\033[?25h\n' >"$tty"
    trap - INT
    LANE="${keys[$i]}"
}

list_catalog() {
    printf 'skills:\n'
    local d
    for d in "$SKILLS_SRC"/*/; do [ -d "$d" ] && printf '  %s\n' "$(basename "$d")"; done
    printf 'config:\n  %s\n' "$CONFIG_ALL"
    printf 'tools:\n  %s\n' "$TOOLS_ALL"
}

# ---- parse args ------------------------------------------------------------
need_val() {
    [ "$#" -ge 2 ] || { err "$1 needs a value"; usage >&2; exit 1; }
}

while [ "$#" -gt 0 ]; do
    case "$1" in
        --skills)   need_val "$@"; shift; SEL_SKILLS="$1"; EXPLICIT_CATEGORY=1 ;;
        --skills=*) SEL_SKILLS="${1#--skills=}"; EXPLICIT_CATEGORY=1 ;;
        --config)   need_val "$@"; shift; SEL_CONFIG="$1"; EXPLICIT_CATEGORY=1 ;;
        --config=*) SEL_CONFIG="${1#--config=}"; EXPLICIT_CATEGORY=1 ;;
        --tools)    need_val "$@"; shift; SEL_TOOLS="$1"; EXPLICIT_CATEGORY=1 ;;
        --tools=*)  SEL_TOOLS="${1#--tools=}"; EXPLICIT_CATEGORY=1 ;;
        --lane)     need_val "$@"; shift; LANE="$1"; EXPLICIT_CATEGORY=1 ;;
        --lane=*)   LANE="${1#--lane=}"; EXPLICIT_CATEGORY=1 ;;
        --no-rules) DO_RULES=0 ;;
        --tool)     need_val "$@"; shift; TOOL="$1" ;;
        --tool=*)   TOOL="${1#--tool=}" ;;
        --list)     DO_LIST=1 ;;
        --dry-run)  DRY_RUN=1 ;;
        --backup)   [ "$CONFLICT_MODE" != force ] || { err "--backup and --force are exclusive"; exit 1; }; CONFLICT_MODE=backup ;;
        --force)    [ "$CONFLICT_MODE" != backup ] || { err "--backup and --force are exclusive"; exit 1; }; CONFLICT_MODE=force ;;
        -q|--quiet) QUIET=1 ;;
        -h|--help)  usage; exit 0 ;;
        -*)         err "unknown option: $1"; usage >&2; exit 1 ;;
        *)
            if [ -z "$TARGET" ]; then TARGET="$1"
            else err "unexpected argument: $1"; exit 1; fi
            ;;
    esac
    shift
done

# ---- --list short-circuit --------------------------------------------------
[ -d "$SKILLS_SRC" ] || { err "source skills not found at $SKILLS_SRC"; exit 3; }
if [ "$DO_LIST" -eq 1 ]; then list_catalog; exit 0; fi

# ---- validate --------------------------------------------------------------
[ -n "$TARGET" ] || TARGET="$PWD"
[ -d "$TARGET" ] || { err "target directory not found: $TARGET"; exit 2; }

TARGET="$(cd "$TARGET" && pwd -P)"
if [ "$TARGET" = "$REPO_DIR" ]; then
    err "refusing to port into the configs repo itself"; exit 1
fi

# Default: nothing requested -> ask the lane question on a TTY; otherwise all
# skills + rules (back-compat for scripts / pipes).
if [ "$EXPLICIT_CATEGORY" -eq 0 ]; then
    if [ -t 0 ] && [ -t 1 ] && [ -r /dev/tty ]; then choose_lane; else SEL_SKILLS="all"; fi
fi

if [ -n "$LANE" ]; then
    [ -z "$SEL_SKILLS" ] || { err "--lane and --skills are exclusive"; exit 1; }
    case "$LANE" in
        writing|coding|both) ;;
        *) err "invalid --lane: $LANE (expected writing|coding|both)"; exit 1 ;;
    esac
    [ -f "$CATALOG" ] || { err "catalog not found at $CATALOG"; exit 3; }
    SEL_SKILLS="$(resolve_lane "$LANE")" || { err "no skills found for lane: $LANE in $CATALOG"; exit 3; }
fi

if [ -n "$SEL_SKILLS" ]; then
    if [ -n "$TOOL" ]; then
        case "$TOOL" in
            claude|ai|cursor) ;;
            *) err "invalid --tool: $TOOL (expected claude|ai|cursor)"; exit 1 ;;
        esac
    else
        TOOL="$(detect_tool "$TARGET")"
    fi
    case "$TOOL" in
        claude)  SKILLS_DEST="$TARGET/.claude/skills"; CTX="$TARGET/CLAUDE.md";                 RULES_MODE=block ;;
        cursor)  SKILLS_DEST="$TARGET/.ai/skills";     CTX="$TARGET/.cursor/rules/configs.mdc"; RULES_MODE="file" ;;
        ai|none) SKILLS_DEST="$TARGET/.ai/skills";     CTX="$TARGET/AGENTS.md";                 RULES_MODE=block ;;
    esac
fi

TMP_DIR="$(mktemp -d)"
trap 'rm -rf "$TMP_DIR"' EXIT

# ---- run -------------------------------------------------------------------
log "Porting configs -> $TARGET"
[ "$DRY_RUN" -eq 1 ] && log "  DRY RUN — previewing only, nothing will be written"

if [ -n "$SEL_SKILLS" ]; then
    display_tool="$TOOL"
    [ "$TOOL" = none ] && display_tool="none (default .ai/ layout)"
    log ""
    sel_label="$SEL_SKILLS"
    [ -n "$LANE" ] && sel_label="lane: $LANE"
    log "Skills ($sel_label) -> ${SKILLS_DEST#"$TARGET"/}/  [tool: $display_tool]"
    copy_skills "$SKILLS_DEST" "$SEL_SKILLS"
    if [ "$DO_RULES" -eq 1 ]; then
        log "Rules  -> ${CTX#"$TARGET"/}"
        if [ "$RULES_MODE" = block ]; then wire_rules "$CTX"; else sync_file "$RULES_SRC" "$CTX"; fi
    fi
    log "Docs   -> .ai/"
    for doc in $AI_DOCS; do
        [ -f "$REPO_DIR/.ai/$doc" ] || { err "missing source: .ai/$doc"; continue; }
        sync_file "$REPO_DIR/.ai/$doc" "$TARGET/.ai/$doc"
    done
    if [ "$DO_RULES" -eq 1 ]; then sync_file "$RULES_SRC" "$TARGET/.ai/rules.md"; fi
fi

if [ -n "$SEL_CONFIG" ]; then
    log ""
    log "Config ($SEL_CONFIG) ->"
    port_config "$SEL_CONFIG"
fi

if [ -n "$SEL_TOOLS" ]; then
    log ""
    log "Tools  ($SEL_TOOLS) -> scripts/install-tools.sh"
    port_tools "$SEL_TOOLS"
fi

log ""
if [ "$DRY_RUN" -eq 1 ]; then
    log "Dry run: would create $CREATED, update $UPDATED, skip $SKIPPED; $UNCHANGED unchanged. Nothing written."
    if [ "$CONFLICTS" -gt 0 ] && [ -z "$CONFLICT_MODE" ]; then
        log "Warning: $CONFLICTS file(s) differ from the configs version — the real run asks per file (backup / force / skip), or pass --backup / --force."
    fi
    log "Re-run without --dry-run to apply."
else
    log "Done: $CREATED created, $UPDATED updated, $SKIPPED skipped, $UNCHANGED unchanged."
    if [ "$SKIPPED" -gt 0 ]; then
        log "Warning: $SKIPPED differing file(s) kept as-is — re-run with --backup or --force to update them."
    fi
fi
