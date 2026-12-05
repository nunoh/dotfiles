# GNOME

Shared GNOME config for Ubuntu and Fedora.

## Settings

[`manifest`](manifest) lists the dconf paths to keep, in groups.

- Save: `scripts/linux/gnome-dump` writes them to `gnome/<group>.ini`.
- Load: `scripts/linux/gnome-load` reads every `gnome/*.ini`.
  `linux/setup` runs it.

To track a new setting, find its path and add it to `manifest`:

```sh
dconf dump / | grep '^\['
```

- A dump saves only values that are set. A reset to a default is not saved.
- Theme values apply as they are. Keep them valid on every distro.

## Extensions

- [Vicinae](https://github.com/dagimg-dot/vicinae-gnome-extension) — clipboard
  and window APIs for the [Vicinae](https://vicinae.com/) launcher
- [Lilypad](https://github.com/shendrew/Lilypad) — hide and reorder top bar icons
- [uSwitch](https://github.com/nunoh/uSwitch) — Alt-Tab with live thumbnails
- [ddcutil](https://extensions.gnome.org/extension/6325/control-monitor-brightness-and-volume-with-ddcutil/)
  — top bar sliders for monitor brightness and volume

List the enabled extensions with `gnome-extensions list --enabled`.
