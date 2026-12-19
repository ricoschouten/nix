# nix

System and home configuration for my machines, as one flake built with
[flake-parts](https://flake.parts) and pinned with [tack](https://github.com/manic-systems/tack).

| Host | Platform | Built with |
| --- | --- | --- |
| `wsl` | NixOS-WSL, x86_64-linux | NixOS + home-manager |
| `aorus` | Desktop PC (Intel i9-10900X, NVIDIA GTX 1050 Ti), x86_64-linux | NixOS + home-manager |
| `mba` | MacBook Air, aarch64-darwin | nix-darwin + home-manager |

## Layout

| Path | Holds |
| --- | --- |
| `flake.nix` | Entry point: loads the pins from `.tack` and every module under `modules/` |
| `.tack/` | `pins.toml` (what to pin), `pins.lock.json` (locked revisions and hashes), `default.nix` (fetcher) |
| `modules/` | flake-parts modules, one topic per folder: `dev`, `editor`, `hosts`, `shell`, `system`, `tui` |
| `modules/hosts/` | One file per host, combining the shared `base` modules with host settings |
| `modules/packages.nix` | Overlay that adds every package in `packages/` to `pkgs` and to the flake's `packages` |
| `packages/<name>/` | A package: `package.nix` plus everything it owns (scripts, data) |
| `secrets/` | agenix secrets, encrypted, with their rules in `agenix-rules.nix` |
| `DEPLOY.md` | How to install `aorus`: from WSL on the PC, from the installer USB, or with nixos-anywhere |
| `HANDOFF.md` | Temporary notes for the first work on `aorus`: how the install went, uncommitted work, what stayed in the WSL home, open decisions |
| `.vscode/` | VS Code settings: nix-ide with nixd, which gets the options of every host from the flake |
| `.github/workflows/` | Releases the hantverk `.mrpack` from `hantverk-v*` tags |

Every `.nix` file under `modules/` is imported automatically by
[import-tree](https://github.com/vic/import-tree); add a file and it is part of the configuration.
Every folder in `packages/` becomes `pkgs.<name>` and `nix build .#<name>`.

| Package | What it is |
| --- | --- |
| `nixos-cli` | The `nixos` command, below |
| `minecraft-server` | The hantverk Fabric server, its packwiz pack, and a dashboard, RCON console and log viewer for it; see [its README](packages/minecraft-server/pack/README.md) |

## Location

The repo lives in `~/repos/ricoschouten/nix`. On the NixOS hosts, `/etc/nixos` is a symlink to it
(a tmpfiles rule in the host's file in `modules/hosts/`), so `nixos-rebuild` and the `nixos` command find it
there. On `aorus` the rule puts the link back at every boot, because `/` starts empty; the repo itself is in
`/home`, which is kept.

## Disk and ephemeral root (aorus)

`aorus` has NixOS on its second NVMe drive, laid out by [disko](https://github.com/nix-community/disko):
a 2 GiB ESP at `/boot` and a LUKS2 container, opened with a passphrase at boot, holding one btrfs
filesystem. Windows stays on the first drive and is started from the firmware's boot menu. Swap is zram only.
Installing it is described in [DEPLOY.md](DEPLOY.md).

The Windows drive can be read from `aorus` with the kernel's `ntfs3` driver
(`sudo mount -t ntfs3 -o ro /dev/disk/by-id/nvme-eui.002538bb015097c6-part3 <dir>`). `qemu-nbd` is installed
to open the WSL disk image (`ext4.vhdx`) that is on it.

| Subvolume | Mounted at | Kept across boots |
| --- | --- | --- |
| `root` | `/` | No. At every boot the initrd moves it to `old_roots/<timestamp>` and creates an empty one; old roots are deleted after 30 days. |
| `home` | `/home` | Yes |
| `nix` | `/nix` | Yes |
| `persist` | `/persist` | Yes. [preservation](https://github.com/nix-community/preservation) bind-mounts the system paths listed in `modules/system/ephemeral-root.nix` and `modules/hosts/aorus.nix` from here (machine id, `/var/lib/nixos`, `/var/log`, systemd coredumps and timer stamps, NetworkManager connections). |

Anything written elsewhere is gone after a reboot. To keep a path, add it to
`preservation.preserveAt."/persist"`. To look in an old root:
`sudo mount -o subvol=/ /dev/mapper/cryptroot /mnt`.

## Daily use

On NixOS (`wsl`, `aorus`), the `nixos` command wraps the usual steps; it picks the host by hostname:

```sh
nixos switch             # rebuild and switch
nixos test | boot        # activate without making it the boot default, or the other way round
nixos build              # build and show what would change (nvd)
nixos update [pin...]    # update tack pins (all, or the pins and groups named), then show what would change
nixos look [pin...]      # show upstream changes without updating
nixos rollback           # back to the previous generation
nixos clean [age]        # delete generations older than age (default 7d) and collect garbage
nixos repl | edit | cd   # nix repl on this config, open it in $EDITOR, print its path
```

On the Mac: `sudo darwin-rebuild switch --flake .#mba` from the repo.

Format with `nix fmt`.

## Pins

`.tack/pins.toml` lists every input. Groups (`system`, `hosts`, `shell`, `tui`, `editor`) can be updated
together with `nixos update <group>`. Besides flakes, tack pins single files: the packwiz installer jars
are `--fixed --unpack=file` pins, so they update and lock like everything else.

```sh
tack add <name> <url>             # add a pin, then use it as inputs.<name>
tack update [pin...]              # same as nixos update, without the diff
tack undo                         # revert the last tack edit
```

## Secrets

Secrets are encrypted with [agenix](https://github.com/ryantm/agenix) to one post-quantum age identity,
`~/.config/age/keys.txt`, which every host has. home-manager decrypts user secrets at activation into
`/run/user/<uid>/agenix/`, and links them where they are used (the git signing key to
`~/.ssh/git-signing-key`). On `aorus`, NixOS decrypts system secrets with the same key into `/run/agenix/`
before it creates the users.

| Secret | Used by | Holds |
| --- | --- | --- |
| `git-signing-key.age` | home-manager, every host | SSH key that signs commits |
| `ricoschouten-password.age` | NixOS on `aorus` | Hash of the login password |

To add or edit a secret, list it in `secrets/agenix-rules.nix`, then run agenix in `secrets/`, where it
finds that file by itself:

```sh
cd secrets
agenix -e <name>.age
```

Users on `aorus` are declared in the configuration (`users.mutableUsers = false`), so a password set with
`passwd` is gone after the next boot. To set or change it, replace the secret and rebuild:

```sh
cd secrets
mkpasswd -m yescrypt | agenix -e ricoschouten-password.age
agenix -d ricoschouten-password.age -i ~/.config/age/keys.txt | grep -c '^[$]y[$]'
```

`mkpasswd` asks for the password once and shows nothing while it is typed. The last line must print `1`:
the secret then holds a yescrypt hash. With anything else in it, nobody can log in after the next boot.

The key must be at `/home/ricoschouten/.config/age/keys.txt`, owned by the user, before the first boot of
`aorus`. Without it the password is not decrypted and nobody can log in; root has no password. To get back
in, press `e` on the entry in the systemd-boot menu, add `systemd.debug_shell`, boot, enter the LUKS
passphrase and switch to tty9 (Ctrl+Alt+F9) for a root shell, then restore the key or the secret.

## Backups

| Path | Back up? | Why |
| --- | --- | --- |
| `~/.config/age/keys.txt` | **Yes, offline** (password manager or similar) | The only key that decrypts `secrets/*.age`. Without it on any host, every secret has to be replaced and re-encrypted, and the signing key re-uploaded to GitHub. On `aorus` it also decrypts the login password. |
| This repo | GitHub is the backup | Push after committing. |
| `secrets/*.age`, `secrets/*.pub` | No | In the repo. |
| `~/.ssh/git-signing-key` | No | Decrypted again at every activation. |
| `aorus`: LUKS passphrase | **Yes, offline** | The only way to open the disk; there is no second key slot or recovery key. |
| `aorus`: LUKS header | **Yes, off the disk**, after installing and after changing the passphrase: `sudo cryptsetup luksHeaderBackup /dev/disk/by-partlabel/disk-main-root --header-backup-file <file>` | If the header is damaged the whole disk is unreadable, even with the passphrase. |
| `aorus`: `/home` | Yes, whatever is not in a repo | Kept across boots, but on one disk and without snapshots. |
| `aorus`: `/persist` | No | Wi-Fi connections, logs and the machine id; all can be recreated. |
| `aorus`: `/`, `/nix`, `/boot` | No | `/` is wiped at every boot; the rest is rebuilt from this repo. |
| Minecraft server data | See [its README](packages/minecraft-server/pack/README.md#backups) | World and settings live outside the repo. |
