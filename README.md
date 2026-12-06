# dotfiles

Personal dotfiles, managed with stow, and setup scripts for a fully configured machine.

## Install

### Prerequisite: git

| System          | Command                        |
| --------------- | ------------------------------ |
| Mac             | `xcode-select --install`       |
| Omarchy         | already installed              |
| Ubuntu / Debian | `sudo apt install -y git curl` |
| Fedora          | `sudo dnf install -y git`      |

### 1. Clone the repo

```sh
git clone https://github.com/nunoh/dotfiles ~/.dotfiles
cd ~/.dotfiles
```

### 2. Run the setup for the machine

#### Mac

| Machine         | Command                      |
| --------------- | ---------------------------- |
| Mac (work)      | `scripts/mac/setup work`     |
| Mac (personal)* | `scripts/mac/setup personal` |
| Mac (server)*   | `scripts/mac/setup server`   |

\* Sign into the App Store first. Setup installs Xcode from it.

#### Omarchy

| Machine                | Command                       |
| ---------------------- | ----------------------------- |
| Omarchy (terra)        | `scripts/omarchy/setup terra` |
| Omarchy (mac)          | `scripts/omarchy/setup mac`   |

#### Ubuntu / Fedora / Debian

| Machine                 | Command                    |
| ----------------------- | -------------------------- |
| Ubuntu / Fedora desktop | `scripts/linux/setup`      |
| Ubuntu / Fedora VM      | `scripts/linux/setup --vm` |
| Debian / Ubuntu server  | `scripts/linux/server`     |

#### Symlinks only

| Machine       | Command             |
| ------------- | ------------------- |
| Symlinks only | `scripts/bootstrap` |

### 3. Do the steps after setup

Setup prints them at the end. The [guides](#guides) list them too, with the
steps before setup. Git and GitHub, if setup did not ask:

```sh
git config --global user.name "Your Name"
git config --global user.email "you@example.com"
gh auth login
```

## Guides

### Setting up a new machine

Steps before and after setup:

- [Mac](docs/Setup-New-Mac.md)
- [Linux](docs/Setup-New-Linux.md)
- [Omarchy](docs/Setup-New-Omarchy.md)

### Other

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
- `omarchy/shared` — Omarchy: Hyprland, bar, plugins, foot, `netpref` (stowed from `omarchy/`)
- `omarchy/terra` — terra only: monitors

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
