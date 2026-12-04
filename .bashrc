
# ~/.bashrc: executed by bash(1) for non-login shells.
# see /usr/share/doc/bash/examples/startup-files (in the package bash-doc)
# for examples

export LANG=en_US.UTF-8
export LC_ALL=en_US.UTF-8

# Omarchy: environment (OMARCHY_PATH + PATH), needed even for non-interactive shells
[[ -r /usr/share/omarchy/default/bash/env-bootstrap ]] && source /usr/share/omarchy/default/bash/env-bootstrap

# If not running interactively, don't do anything
case $- in
    *i*) ;;
      *) return;;
esac

# Omarchy defaults (mise, starship, zoxide, aliases); everything below overrides them
[[ -n "${OMARCHY_PATH:-}" && -r "$OMARCHY_PATH/default/bash/rc" ]] && source "$OMARCHY_PATH/default/bash/rc"

# -----------------------------------------------------------
# First-run setup: runs setup.sh once on a fresh system
# -----------------------------------------------------------
if [ ! -f "$HOME/.setup-complete" ]; then
    _setup_script="$(dirname "$(readlink -f "${BASH_SOURCE[0]}")" 2>/dev/null)/scripts/setup.sh"
    if [ -f "$_setup_script" ]; then
        echo "First login detected — running setup.sh..."
        bash "$_setup_script" && source "$HOME/.bashrc"
        return
    fi
    unset _setup_script
fi

#No browser
alias jupyter-notebook="~/.local/bin/jupyter-notebook --no-browser"

# don't put duplicate lines or lines starting with space in the history.
# See bash(1) for more options
HISTCONTROL=ignoreboth

# append to the history file, don't overwrite it
shopt -s histappend

# for setting history length see HISTSIZE and HISTFILESIZE in bash(1)
HISTSIZE=10000
HISTFILESIZE=10000

# check the window size after each command and, if necessary,
# update the values of LINES and COLUMNS.
shopt -s checkwinsize

# If set, the pattern "**" used in a pathname expansion context will
# match all files and zero or more directories and subdirectories.
#shopt -s globstar

# make less more friendly for non-text input files, see lesspipe(1)
[ -x /usr/bin/lesspipe ] && eval "$(SHELL=/bin/sh lesspipe)"

# set variable identifying the chroot you work in (used in the prompt below)
if [ -z "${debian_chroot:-}" ] && [ -r /etc/debian_chroot ]; then
    debian_chroot=$(cat /etc/debian_chroot)
fi

# set a fancy prompt (non-color, unless we know we "want" color)
case "$TERM" in
    xterm-color|*-256color) color_prompt=yes;;
esac

# uncomment for a colored prompt, if the terminal has the capability; turned
# off by default to not distract the user: the focus in a terminal window
# should be on the output of commands, not on the prompt
#force_color_prompt=yes

if [ -n "$force_color_prompt" ]; then
    if [ -x /usr/bin/tput ] && tput setaf 1 >&/dev/null; then
	# We have color support; assume it's compliant with Ecma-48
	# (ISO/IEC-6429). (Lack of such support is extremely rare, and such
	# a case would tend to support setf rather than setaf.)
	color_prompt=yes
    else
	color_prompt=
    fi
fi

# Print current git branch, or empty string if not in a repo.
__git_branch() {
  GIT_OPTIONAL_LOCKS=0 git symbolic-ref --short HEAD 2>/dev/null
}

if [ "$color_prompt" = yes ]; then
    PS1='${debian_chroot:+($debian_chroot)}\[\033[01;32m\]\u@\h\[\033[00m\]:\[\033[01;34m\]\w\[\033[00m\]$( b=$(__git_branch); [ -n "$b" ] && printf " \[\033[00;33m\](%s)\[\033[00m\]" "$b" )\$ '
else
    PS1='${debian_chroot:+($debian_chroot)}\u@\h:\w$( b=$(__git_branch); [ -n "$b" ] && printf " (%s)" "$b" )\$ '
fi
unset color_prompt force_color_prompt

# If this is an xterm set the title to user@host:dir
case "$TERM" in
xterm*|rxvt*)
    PS1="\[\e]0;${debian_chroot:+($debian_chroot)}\u@\h: \w\a\]$PS1"
    ;;
*)
    ;;
esac

# Color support: GNU ls (Linux) uses --color=auto; BSD ls (macOS) uses CLICOLOR from .bash_profile
case "$(uname -s)" in
  Linux*)
    if [ -x /usr/bin/dircolors ]; then
      test -r ~/.dircolors && eval "$(dircolors -b ~/.dircolors)" || eval "$(dircolors -b)"
      alias ls='ls --color=auto'
      alias grep='grep --color=auto'
      alias fgrep='fgrep --color=auto'
      alias egrep='egrep --color=auto'
    fi
    ;;
  Darwin*)
    alias ls='ls -F'
    alias grep='grep --color=auto'
    ;;
esac

# colored GCC warnings and errors
#export GCC_COLORS='error=01;31:warning=01;35:note=01;36:caret=01;32:locus=01:quote=01'

# some more ls aliases
alias ll='ls -alF'
alias la='ls -A'
alias l='ls -CF'

# Add an "alert" alias for long running commands.  Use like so:
#   sleep 10; alert
alias alert='notify-send --urgency=low -i "$([ $? = 0 ] && echo terminal || echo error)" "$(history|tail -n1|sed -e '\''s/^\s*[0-9]\+\s*//;s/[;&|]\s*alert$//'\'')"'

# Alias definitions.
# You may want to put all your additions into a separate file like
# ~/.bash_aliases, instead of adding them here directly.
# See /usr/share/doc/bash-doc/examples in the bash-doc package.

if [ -f ~/.bash_aliases ]; then
    . ~/.bash_aliases
fi

# enable programmable completion features (you don't need to enable
# this, if it's already enabled in /etc/bash.bashrc and /etc/profile
# sources /etc/bash.bashrc).
if ! shopt -oq posix; then
  if [ -f /usr/share/bash-completion/bash_completion ]; then
    . /usr/share/bash-completion/bash_completion
  elif [ -f /etc/bash_completion ]; then
    . /etc/bash_completion
  fi
fi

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

# --------------------------------------------------
# Tool-chain sourcing (installed by setup.sh)
# --------------------------------------------------

# SDKMAN
export SDKMAN_DIR="$HOME/.sdkman"
[[ -s "$SDKMAN_DIR/bin/sdkman-init.sh" ]] && source "$SDKMAN_DIR/bin/sdkman-init.sh"

# ~/.local/bin (pip --user, bat/fd symlinks)
export PATH="$HOME/.local/bin:$PATH"

# NVM (Node Version Manager)
export NVM_DIR="$HOME/.nvm"
[ -s "$NVM_DIR/nvm.sh" ]             && source "$NVM_DIR/nvm.sh"
[ -s "$NVM_DIR/bash_completion" ]    && source "$NVM_DIR/bash_completion"
