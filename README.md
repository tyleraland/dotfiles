# dotfiles

Shortcuts, aliases and editor settings for any machine.

```sh
git clone https://github.com/tyleraland/dotfiles ~/Code/dotfiles
~/Code/dotfiles/install.sh            # shell, tmux, git, vim
~/Code/dotfiles/install.sh desktop    # also Herdr and Hammerspoon
```

`~/.zshrc`, `~/.tmux.conf` and `~/.gitconfig` are each machine's own. They load the shared
part from `config/` and can override it. Tool paths, names, emails and anything private go
in those files, never here: this repo is public.
