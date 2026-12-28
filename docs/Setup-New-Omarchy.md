# Set up a new Omarchy machine

## Before

- On the old machine: push dotfile changes, back up `~/.ssh` and
  `~/.zsh_history`.
- Install Omarchy ([official guide](https://omarchy.org/manual/getting-started/)):
  - PC: [ISO](https://omarchy.org/#install) on a USB stick, Secure Boot off.
  - Mac: on macOS 15+, `brew install omacom/mac/omarchy`, then run the
    Omarchy Installer ([Mac support](https://omarchy.org/manual/mac-support/)).

## Setup

| Machine | Command                                   | Adds to shared                                    |
| ------- | ----------------------------------------- | ------------------------------------------------- |
| PC      | `~/.dotfiles/scripts/omarchy/setup pc`    | Spotify, Steam, Sunshine, LM Studio, Superwhisper |
| Mac     | `~/.dotfiles/scripts/omarchy/setup mac`   | Spotify web app                                   |

Plain `setup` picks the machine from the CPU: Mac on Arm, PC otherwise.

Shared: dev tools, Zed, Ghostty, coding agents, fonts, voxtype, Firefox,
Tailscale, OWE. Then `bootstrap`, the theme, icons and font, the OWE theme
hook, and the radio-atlas and Expose plugins.

## After

Setup prints these (`--steps` shows them again):

1. Git and GitHub:

   ```sh
   gh auth login
   git config --global user.name "Your Name"
   git config --global user.email "you@example.com"
   ```

2. `sudo tailscale up`
3. Sign into the browser
4. Run `scripts/trust-bee-ca` to trust the home server's certificates
5. Install the [SuperN](https://github.com/nunoh/superN/releases/latest/download/supern.xpi) extension in Firefox
6. Optional: copy `~/.ssh` and `~/.zsh_history`
7. PC, optional: `omarchy setup security secure boot`

By hand:

- [LaunchKnife](https://github.com/nunoh/LaunchKnife) (`SUPER+SPACE`; until then, the Omarchy menu)
- [uSwitch](https://github.com/nunoh/uSwitch) (`SUPER+TAB`): `make install-omarchy` in its repo
- Machine-local Hyprland extras: `~/.config/hypr/local.lua`

## Notes

- `omarchy/shared`: both machines. `omarchy/pc` and `omarchy/mac`: each
  machine's keyboard, bar (`shell.json`) and dictation, plus the PC's monitors and
  `netpref`, and the Mac's trackpad.
