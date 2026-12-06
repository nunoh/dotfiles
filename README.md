# dotfiles

Personal dotfiles, managed with stow.

## Install

Get git:

| System          | Command                             |
| --------------- | ----------------------------------- |
| Mac             | `xcode-select --install`            |
| Ubuntu / Debian | `sudo apt install -y git curl`      |
| Fedora          | `sudo dnf install -y git`           |

Then clone the repo:

```sh
git clone https://github.com/nunoh/dotfiles ~/.dotfiles
cd ~/.dotfiles
```

Then run the setup for the machine:

| Machine                 | Command                      |
| ----------------------- | ---------------------------- |
| Mac (work)              | `scripts/mac/setup work`     |
| Mac (personal)*         | `scripts/mac/setup personal` |
| Mac (server)*           | `scripts/mac/setup server`   |
| Ubuntu / Fedora desktop | `scripts/linux/setup`        |
| Ubuntu / Fedora VM      | `scripts/linux/setup --vm`   |
| Debian / Ubuntu server  | `scripts/linux/server`       |
| Symlinks only           | `scripts/bootstrap`          |

\* Sign into the App Store first. Setup installs Xcode from it.

Git and GitHub (optional):

```sh
git config --global user.name "Your Name"
git config --global user.email "you@example.com"
gh auth login
```

## Guides

- [Setup New Mac](docs/Setup-New-Mac.md) — steps before and after setup
- [Setup New Linux](docs/Setup-New-Linux.md) — steps before and after setup
- [Time Machine](docs/Time-Machine.md) — Mac backups
- [GNOME](gnome/README.md) — settings sync and extensions

## Stowed packages

- `zsh` — shell startup, plugins
- `shell` — aliases, exports, functions
- `git` — config, ignore rules
- `vim`
- `tmux`
- `ghostty`
- `zed`
- `mise` — Node version
- `cmux` — macOS only
- `hammerspoon` — macOS only
- `mackup` — app settings through Dropbox, macOS only
- `linux` — Linux desktop extras

```sh
stow tmux          # install
stow -D tmux       # uninstall
stow -R tmux       # restow
stow -n -v tmux    # dry run
```

## Reference only

Copy by hand when needed.

- `iterm`
- `sublime`
- `vscode`
- `keyd`
- `cheatsheets`
- `img`

macOS system settings live in `scripts/mac/defaults`.

## Notes

- `~/.zprofile` and `~/.zshrc` are machine-local and source `zsh/*.shared`.
- Node uses mise (fnm as a fallback). Python uses uv.
- Run `refresh-completions` after you update Tickoist or litenv.
- `cmux.json` is git-ignored because it holds a password.
  Update `cmux.json.example` by hand.
- `scripts/bootstrap` backs up real files over stowed links as `*.pre-stow.bak`.
