# Set up a new Linux desktop

For Ubuntu and Fedora with GNOME.

## Before

- Push dotfile changes.
- Back up `~/.ssh` and `~/.zsh_history`.

## Setup

- Bare metal: `~/.dotfiles/scripts/linux/setup`
- VM: `~/.dotfiles/scripts/linux/setup --vm`

## After

Every machine:

- Restore `~/.ssh` and `~/.zsh_history`.
- Install the GNOME extensions ([gnome/README.md](../gnome/README.md)).

Bare metal:

- Reboot for the NVIDIA drivers. Check with `nvidia-smi`.
- Log out and in, then check the monitor controls with `ddcutil detect`.
  If it fails, turn on DDC/CI in the monitor menu.
