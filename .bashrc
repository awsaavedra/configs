# shellcheck shell=bash
# configs repo shell add-on — sourced from Omarchy's ~/.bashrc (setup.sh adds
# the source line). Omarchy's default rc already provides PATH (~/.local/bin),
# history, prompt (starship), ls (eza), zoxide and completion; only additions
# live here.

# Interactive shells only
[[ $- == *i* ]] || return 0

# fzf: open selected file in vim on enter
vf() { local file; file=$(fzf) && vim "$file"; }

# rg+fzf: search regex (case-insensitive) across files, open at matched line in vim
vr() {
  local sel file line
  sel=$(rg -i --line-number --no-heading --color=never "$@" | fzf) || return
  file=$(echo "$sel" | cut -d: -f1)
  line=$(echo "$sel" | cut -d: -f2)
  vim +"$line" "$file"
}
vg() { vr "$@"; }

# herdr: run monolithic by default so closing the terminal kills all local
# panes/agents (no persistent background server). Explicit subcommands and
# flags (session/server/status/--remote/--session/etc.) pass through unchanged.
herdr() {
  if [ "$#" -eq 0 ]; then
    command herdr --no-session
  else
    command herdr "$@"
  fi
}
