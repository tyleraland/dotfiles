# Shared shell settings. ~/.zshrc loads this first, so whatever it sets wins.

# Completion, with Homebrew's if it's there (-u: those files can belong to another account)
[[ -d /opt/homebrew/share/zsh/site-functions ]] && fpath=(/opt/homebrew/share/zsh/site-functions $fpath)
autoload -Uz compinit && compinit -u

# Scripts in this repo's bin/ (this file is a link into the repo, so resolve it to find bin/)
path+=(${${(%):-%x}:A:h:h:h}/bin)

# vi keys. Ctrl-R searches history, with fzf if it's installed.
export EDITOR=vim VISUAL=vim
bindkey -v
KEYTIMEOUT=1
bindkey '^?' backward-delete-char   # backspace past where insert mode began
bindkey '^R' history-incremental-search-backward
if (( $+commands[fzf] )); then source <(fzf --zsh); fi

# Ctrl-S and Ctrl-Q reach programs instead of freezing the terminal
[[ -t 0 ]] && stty -ixon

# Ctrl-D on an empty line: press it twice to leave
setopt ignore_eof
ctrl-d-twice() {
  if [[ -n $BUFFER ]]; then zle delete-char-or-list
  elif [[ $LASTWIDGET == ctrl-d-twice ]]; then exit
  else zle -M 'Press Ctrl-D again to leave'
  fi
}
zle -N ctrl-d-twice
bindkey -M viins '^D' ctrl-d-twice
bindkey -M vicmd '^D' ctrl-d-twice

# History, shared live between open terminals. A command typed after a space isn't saved.
HISTFILE=${HISTFILE:-~/.zsh_history}
HISTSIZE=50000
SAVEHIST=50000
setopt share_history hist_ignore_dups hist_ignore_space

# Prompt: [virtualenv] folder branch* / $, red after a command that failed
autoload -Uz vcs_info
zstyle ':vcs_info:*' enable git
zstyle ':vcs_info:git:*' check-for-changes true
zstyle ':vcs_info:git:*' stagedstr '*'
zstyle ':vcs_info:git:*' unstagedstr '*'
zstyle ':vcs_info:git:*' formats ' %b%u%c'
zstyle ':vcs_info:git:*' actionformats ' %b (%a)%u%c'
VIRTUAL_ENV_DISABLE_PROMPT=1
prompt-parts() {
  vcs_info
  prompt_venv=
  [[ -n $VIRTUAL_ENV ]] && prompt_venv="%F{blue}[${VIRTUAL_ENV:t}]%f "
}
precmd_functions+=(prompt-parts)
setopt prompt_subst
PROMPT='${prompt_venv}%F{green}%~%F{red}${vcs_info_msg_0_}%f
%(?..%F{red})$%f '

# Aliases
if [[ $OSTYPE == darwin* ]]; then alias ls='ls -G'; else alias ls='ls --color=auto'; fi
alias grep='grep --color=auto'

# Today's date, 2026-01-31
dt() { date +%F }

# host:/full/path, to paste into scp
abspath() { print -r -- "$HOST:${1:a}" }

# Compare the first N lines of two files
diffhead() {
  (( $# == 3 )) || { print -u2 'Usage: diffhead lines file1 file2'; return 1 }
  vimdiff <(head -n $1 $2) <(head -n $1 $3)
}

# Show the host as the tab's title while connected
ssh() {
  [[ -t 1 ]] || { command ssh "$@"; return }
  print -rn -- $'\e]0;'"$*"$'\a'
  { command ssh "$@" } always { print -rn -- $'\e]0;'"${HOST%%.*}"$'\a' }
}
