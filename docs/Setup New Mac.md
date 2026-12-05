# Set up a new Mac

## Before

- Commit and push dotfile changes.
- Back up `~/.ssh` and `.zsh_history`.
- Make a Time Machine backup ([Time Machine.md](Time%20Machine.md)).
- On the new Mac, sign into the Mac App Store. Every profile installs Xcode
  from it.

If macOS opens the Command Line Tools installer, finish it and rerun the same
command.

## Work

```sh
git clone https://github.com/nunoh/dotfiles ~/.dotfiles
~/.dotfiles/scripts/mac/setup work
```

## Personal

```sh
git clone https://github.com/nunoh/dotfiles ~/.dotfiles
~/.dotfiles/scripts/mac/setup personal
```

Personal also installs personal apps and Mac App Store apps.

## Server

For a MacBook that runs as an always-on server (SSH, Screen Sharing, local AI
models, building Mac apps). Same apps as work, no personal apps.

```sh
git clone https://github.com/nunoh/dotfiles ~/.dotfiles
~/.dotfiles/scripts/mac/setup server
```

It also sets server power and access settings (asks for sudo): no sleep on the charger,
wake on LAN, Remote Login, Screen Sharing, and no automatic macOS installs.
Then set System Settings > Battery > Charge Limit to 80%.

## Symlinks

`mac/setup` runs this automatically. If setup stops early, or to refresh the
links, run:

```sh
~/.dotfiles/scripts/bootstrap
```

## Finish

```sh
gh auth login
git config -f ~/.gitconfig.local user.name "Your Name"
git config -f ~/.gitconfig.local user.email "you@example.com"
```

- Restore `~/.ssh` and `.zsh_history`.
- Open Hammerspoon and grant Accessibility permission.
- Sign into the installed apps.
- On a personal Mac, install LaunchKnife.
- On a personal Mac, set up Time Machine to the home server: run `brew services start asimov`
  and `~/.dotfiles/scripts/mac/tm-exclude`, then add the destination
  ([Time Machine.md](Time%20Machine.md)).
