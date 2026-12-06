# Set up a new Omarchy machine

## Before

On the old machine:

- Push dotfile changes.
- Back up `~/.ssh` and `~/.zsh_history`.

On the new machine, install Omarchy:

| Machine | How                                                                                                                                                 |
| ------- | --------------------------------------------------------------------------------------------------------------------------------------------------- |
| terra   | Download the ISO from [omarchy.org](https://omarchy.org/#install), write it to a USB stick, turn off Secure Boot, and boot from the stick.           |
| mac     | On macOS 15 or later, run `brew install omacom/mac/omarchy`, open the Omarchy Installer, and follow its steps. See [Mac support](https://omarchy.org/manual/mac-support/). |

The official guide is [Installing Omarchy](https://omarchy.org/manual/getting-started/).

## Setup

Clone the repo (see the [README](../README.md)), then run:

| Machine | Command                                    | What it is                                                     |
| ------- | ------------------------------------------ | -------------------------------------------------------------- |
| terra   | `~/.dotfiles/scripts/omarchy/setup terra`  | Shared tools and apps, plus Spotify, Steam, Sunshine, LM Studio |
| mac     | `~/.dotfiles/scripts/omarchy/setup mac`    | Shared tools and apps, plus Spotify as a web app               |

Shared: shell and dev tools, Zed, Ghostty, the coding agents, fonts, voxtype,
Firefox, Tailscale, and OWE. Setup then runs `scripts/bootstrap`, which stows
`omarchy/shared` and the machine's own package (`omarchy/terra`), and adds the
OWE theme hook and the radio-atlas plugin.

## After

Setup prints these steps at the end. To show them again, run
`scripts/omarchy/setup <machine> --steps`. Do them in order:

1. Set up git and GitHub:

   ```sh
   gh auth login
   git config --global user.name "Your Name"
   git config --global user.email "you@example.com"
   ```

2. Sign into Tailscale: `sudo tailscale up`
3. Sign into the browser
4. Optional: copy `~/.ssh` and `~/.zsh_history` from the old machine
5. terra, optional: turn Secure Boot back on with
   `omarchy setup security secure boot`

Not done by setup:

- [LaunchKnife](https://github.com/nunoh/LaunchKnife) (`ALT+SPACE`) is
  installed by hand.
- Machine-local Hyprland extras go in `~/.config/hypr/local.lua`, which
  `hyprland.lua` loads when it exists. It is not in the repo.

## Notes

- `omarchy/shared` is stowed on both machines: `hypr/`, `omarchy/shell.json`,
  the menu, branding, the `nuno.netpref` and `nuno.workspaces` plugins, the
  `netpref` script, and foot.
- `omarchy/terra` holds terra's `hypr/monitors.lua`. The mac keeps the one
  Omarchy's installer writes.
- `nuno.workspaces` is a clone of Omarchy's built-in workspaces widget. The top
  of `Workspaces.qml` names the Omarchy version it is merged with. After an
  Omarchy update, three-way merge the new built-in into it.
