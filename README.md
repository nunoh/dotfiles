# dotfiles

Personal dotfiles, managed with stow, and setup scripts for a fully configured machine.

## Setup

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

Links the dotfiles and sets up zsh. Installs no packages or apps.

### 3. Do the after-setup steps

Setup prints them at the end. The guides have them too:

#### Guides

- [Mac](docs/Setup-New-Mac.md)
- [Omarchy](docs/Setup-New-Omarchy.md)
- [Linux](docs/Setup-New-Linux.md)
- [Time Machine](docs/Time-Machine.md) — Mac backups
- [GNOME](gnome/README.md) — settings sync and extensions

## Stowed packages

Folders that `scripts/bootstrap` links into your home folder.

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
- `omarchy/shared` — Omarchy, both machines
- `omarchy/terra` — Omarchy, terra only

```sh
stow tmux          # install
stow -D tmux       # uninstall
stow -R tmux       # restow
stow -n -v tmux    # dry run
```

Omarchy packages live in `omarchy/`:

```sh
stow -d omarchy -t ~ --no-folding shared   # install
stow -d omarchy -t ~ -D shared             # uninstall
```

## Reference only

Not linked. Copy or consult when needed.

- `firefox` — `userChrome.css`
- `cheatsheets`
- `img`

macOS system settings live in `scripts/mac/defaults`.

## Notes

- `~/.zprofile` and `~/.zshrc` are machine-local and source `zsh/*.shared`.
- Node uses mise (fnm as a fallback). Python uses uv.
- After updating Tickoist, litenv or nh, run `refresh-completions` to update their zsh tab completion.
- `cmux.json` is git-ignored because it holds a password.
  Update `cmux.json.example` by hand.
- `scripts/bootstrap` backs up real files over stowed links as `*.pre-stow.bak`.
- Omarchy: machine-local Hyprland extras go in `~/.config/hypr/local.lua`.
