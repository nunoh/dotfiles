# Time Machine

Weekly backup to a network share. It is insurance against a lost Mac.
A new Mac gets a fresh `mac/setup`, not a restore.

## Exclusions

- [`scripts/mac/tm-exclude`](../scripts/mac/tm-exclude): apps, toolchains,
  caches, and cloud-synced folders
- [asimov](https://github.com/AsimovMac/asimov): `node_modules`, `target`,
  `Pods`, and other dependency folders

## Setup

```sh
brew install asimov
brew services start asimov
~/.dotfiles/scripts/mac/tm-exclude
```

1. System Settings → General → Time Machine → Add Backup Disk → the share.
   If it does not show, connect once in Finder (`smb://<server>/<share>`).
2. Set **Back up frequency** to **Automatically Every Week**.
3. Run the first backup on Ethernet:
   `caffeinate -i tmutil startbackup --block`

## Restore

- Same Mac: Time Machine menu → Browse Time Machine Backups.
- Other Mac: open the `.sparsebundle` on the share.

## Commands

```sh
tmutil latestbackup                        # last backup
tmutil startbackup --auto                  # back up now
tmutil isexcluded <path>                   # check a path
tmutil addexclusion <path>                 # exclude a folder (sticky)
sudo tmutil removeexclusion -p <path>      # undo a fixed-path exclusion
~/.dotfiles/scripts/mac/tm-exclude --list  # list fixed-path exclusions
```

Some `tmutil` commands need Full Disk Access for the terminal app.
