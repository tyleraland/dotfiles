#!/bin/bash
# Sets up these dotfiles. Safe to run again.
#
#   ./install.sh            shell, tmux, git and vim: any machine
#   ./install.sh desktop    also Herdr and Hammerspoon: a Mac you sit at
#
# Names in Manifest (and Manifest.desktop) are linked from the home folder: vimrc
# becomes ~/.vimrc. ~/.zshrc, ~/.tmux.conf and ~/.gitconfig stay each machine's own
# files and load the shared part with one line at the top, so what installers add to
# them, and anything private, stays out of this repo.

set -eu
SRC="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
BAK="$SRC/.backup/$(date +%Y%m%d-%H%M%S)"

case "${1:-}" in
    '')      manifests=("$SRC/Manifest") ;;
    desktop) manifests=("$SRC/Manifest" "$SRC/Manifest.desktop") ;;
    *)       echo "Usage: $0 [desktop]" >&2; exit 1 ;;
esac

# Link ~/.<name> to the repo, first moving a real file or folder there to .backup
link() {
    local from="$SRC/$1" to="$HOME/.$1"
    [[ -L $to && $(readlink "$to") == "$from" ]] && return
    mkdir -p "$(dirname "$to")"
    if [[ -e $to && ! -L $to ]]; then
        mkdir -p "$(dirname "$BAK/$1")"
        mv "$to" "$BAK/$1"
        echo "moved ~/.$1 to $BAK/$1"
    fi
    ln -sfn "$from" "$to"
    echo "linked ~/.$1"
}

# Put a line at the top of one of the machine's own files
load() {
    local file="$HOME/$1" line="$2" target rest=
    if [[ -L $file ]]; then
        target=$(readlink "$file")
        if [[ $target != "$SRC"/* ]]; then
            echo "skipped ~/$1: it's a link to $target. Put this at the top there: $line"
            return
        fi
        rm "$file"   # linked by an older install.sh; the shared part replaces it
        echo "unlinked ~/$1 from this repo"
    fi
    grep -qxF -- "$line" "$file" 2>/dev/null && return
    [[ -f $file ]] && rest=$(cat "$file"; echo .) && rest=${rest%.}
    printf '%s\n%s' "$line" "$rest" > "$file"
    echo "added to ~/$1: $line"
}

while read -r name; do
    [[ -n $name ]] && link "$name"
done < <(cat "${manifests[@]}")

load .zshrc 'source ~/.config/zsh/shared.zsh'
load .tmux.conf 'source-file ~/.config/tmux/shared.conf'
load .gitconfig '[include] path = ~/.config/git/shared'

# Herdr saves its settings to this file and zoom depends on the screen, so it's only a start
if [[ ${1:-} == desktop && ! -e ~/.config/herdr-app/settings.json ]]; then
    cp "$SRC/config/herdr-app/settings.json" ~/.config/herdr-app/settings.json
    echo "copied ~/.config/herdr-app/settings.json"
fi

# Vim plugins
for repo in altercation/vim-colors-solarized preservim/nerdtree; do
    dir="$SRC/vim/bundle/${repo#*/}"
    [[ -d $dir ]] || git clone --quiet --depth 1 "https://github.com/$repo" "$dir"
done

git config --global --includes user.email >/dev/null ||
    echo "git has no name and email here yet: git config --global user.name ... and user.email ..."
