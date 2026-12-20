# dotfiles

Shortcuts, aliases and editor settings.

```sh
git clone https://github.com/tyleraland/dotfiles ~/Code/dotfiles
~/Code/dotfiles/install.sh            # shell, tmux, git, vim
~/Code/dotfiles/install.sh desktop    # also Herdr and Hammerspoon, for Macs where I use the desktop GUI
```

`~/.zshrc`, `~/.tmux.conf` and `~/.gitconfig` are each machine's own. They load the shared
part from `config/` and can override it. Tool paths, names and emails go in those files.

Scripts in `bin/` are on the zsh `PATH`. Git diffs page through [delta](https://github.com/dandavison/delta)
(`brew install git-delta`).
