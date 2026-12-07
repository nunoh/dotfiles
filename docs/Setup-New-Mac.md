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
6. Run `scripts/mac/launch-apps` to add the login items, open the apps and set
   them up
7. Personal: run `scripts/mac/firefox` to link the Firefox settings, then
   restart Firefox
8. Personal: run `scripts/trust-bee-ca` to trust the home server's
   certificates (needs `gh auth login`)
9. Personal: install SuperN. Open this link in Firefox and click Add. It
   updates itself after that.

   ```text
   https://github.com/nunoh/superN/releases/latest/download/supern.xpi
   ```

10. Personal, optional: set up [Time Machine](Time-Machine.md)
11. Server: if SSH is off, turn on Remote Login in System Settings → General →
    Sharing
12. Server: set System Settings → Battery → Charge Limit to 80%
13. Server: install voxl: `cargo install voxl-server`
14. Optional: copy `~/.ssh` and `~/.zsh_history` from the old Mac
