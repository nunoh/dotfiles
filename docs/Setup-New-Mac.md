# Set up a new Mac

## Before

On the old Mac:

- Push dotfile changes.
- Back up `~/.ssh` and `~/.zsh_history`.
- Make a Time Machine backup.
- Personal: run `mackup backup` to copy app settings to Dropbox.

On the new Mac (personal and server only):

- Sign into the App Store. Setup installs Xcode from it.

## Setup

| Profile  | Command                                  | What it is                                            |
| -------- | ---------------------------------------- | ----------------------------------------------------- |
| Work     | `~/.dotfiles/scripts/mac/setup work`     | Base tools and apps                                   |
| Personal | `~/.dotfiles/scripts/mac/setup personal` | Work, plus Xcode, personal apps, and App Store apps   |
| Server   | `~/.dotfiles/scripts/mac/setup server`   | Work, plus Xcode, SSH, Screen Sharing, and no sleep   |

## After

Every Mac:

- Restore `~/.ssh` and `~/.zsh_history`.

Personal:

- Install [LaunchKnife](https://github.com/nunoh/LaunchKnife).
- Set up [Time Machine](Time-Machine.md).

Server:

- Set System Settings → Battery → Charge Limit to 80%.
- Install voxl: `cargo install voxl-server`.
