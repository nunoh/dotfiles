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

Setup prints these steps at the end, for the profile. To show them again, run
`scripts/mac/setup <profile> --steps`. Do them in order:

1. Log out and in to apply the macOS settings
2. Sign into the browser and Gmail
3. Personal: sign into Dropbox, wait for the sync and run `mackup restore`
4. Set up git and GitHub:

   ```sh
   gh auth login
   git config --global user.name "Your Name"
   git config --global user.email "you@example.com"
   ```

5. Personal and server: if Xcode or (personal)
   [LaunchKnife](https://github.com/nunoh/LaunchKnife) is missing, run setup
   again. Xcode needs the App Store sign-in first.
6. Run `scripts/mac/launch-apps` to open the apps and set them up
7. Personal: install the SuperN extension in Firefox
8. Personal, optional: set up [Time Machine](Time-Machine.md)
9. Server: if SSH is off, turn on Remote Login in System Settings → General →
   Sharing
10. Server: set System Settings → Battery → Charge Limit to 80%
11. Server: install voxl: `cargo install voxl-server`
12. Optional: copy `~/.ssh` and `~/.zsh_history` from the old Mac
