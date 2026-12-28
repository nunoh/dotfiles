# dotfiles

Personal dotfiles, managed with stow, and setup scripts for a fully configured machine.

## Setup

### Prerequisite: git

| System          | Command                        |
| --------------- | ------------------------------ |
| macOS           | `xcode-select --install`       |
| Omarchy         | already installed              |
| Ubuntu / Debian | `sudo apt install -y git curl` |
| Fedora          | `sudo dnf install -y git`      |

### 1. Clone the repo

```sh
git clone https://github.com/nunoh/dotfiles ~/.dotfiles
cd ~/.dotfiles
```

### 2. Run the setup for the machine

#### macOS

| Machine           | Command                      |
| ----------------- | ---------------------------- |
| macOS (work)      | `scripts/mac/setup work`     |
| macOS (personal)* | `scripts/mac/setup personal` |
| macOS (server)*   | `scripts/mac/setup server`   |

\* Sign into the App Store first. Setup installs Xcode from it.

#### Omarchy

| Machine       | Command                       |
| ------------- | ----------------------------- |
| Omarchy (PC)  | `scripts/omarchy/setup`       |
| Omarchy (Mac) | `scripts/omarchy/setup --mac` |

On Arm, plain `setup` picks the Mac on its own.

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

- [macOS](docs/Setup-New-Mac.md)
- [Omarchy](docs/Setup-New-Omarchy.md)
- [Linux](docs/Setup-New-Linux.md)
- [Time Machine](docs/Time-Machine.md) — macOS backups
- [GNOME](gnome/README.md) — settings sync and extensions

## Stowed packages

Folders that `scripts/bootstrap` links into your home folder.

| Package          | Where           | What                                          |
| ---------------- | --------------- | --------------------------------------------- |
| `zsh`            | All             | Shell startup, plugins                        |
| `shell`          | All             | Aliases, exports, functions                   |
| `git`            | All             | Config, ignore rules                          |
| `mise`           | All             | Node version                                  |
| `zed`            | All             | On Omarchy, a local copy of the settings      |
| `vim`            | All             | Minimal editing defaults                      |
| `tmux`           | All             | Mouse, vim-style panes, status bar, plugins   |
| `ghostty`        | All but Omarchy | Omarchy manages it                            |
| `hammerspoon`    | macOS           | Browser routing, Spaces, app hotkeys          |
| `cmux`           | macOS           | Settings, workspace and pane scripts          |
| `mackup`         | macOS           | App settings through Dropbox                  |
| `omarchy/shared` | Omarchy         | Hyprland, menu, foot, plugins                 |
| `omarchy/pc`     | Omarchy, PC     | Bar, monitors, keyboard, `netpref`            |
| `omarchy/mac`    | Omarchy, Mac    | Bar, keyboard, trackpad                       |
| `linux`          | Linux, not Mac  | Desktop extras                                |

To link or unlink one package manually, from `~/.dotfiles`:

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
- `iterm`
- `cheatsheets`
- `img`

macOS system settings live in `scripts/mac/defaults`.
`scripts/linux/setup` copies `keyd` to `/etc/keyd`.

## Notes

- `~/.zprofile` and `~/.zshrc` are machine-local and source `zsh/*.shared`.
- Node uses mise (fnm as a fallback). Python uses uv.
- `cmux.json` is git-ignored because it holds a password.
  Update `cmux.json.example` by hand.
- `scripts/bootstrap` backs up real files over stowed links as `*.pre-stow.bak`.
- Omarchy: machine Hyprland settings go in `hypr/machine.lua`, local ones in `~/.config/hypr/local.lua`.
