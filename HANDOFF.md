# Handoff: picking up on aorus

Notes for the first sessions on the bare-metal install. Written on 2026-12-19 in WSL on the same PC, before
the install, and updated the same day from `aorus` after the first boot. This file is temporary: once
everything in it is done or moved elsewhere, delete it.

Installing is in [DEPLOY.md](DEPLOY.md); this file holds what is not part of the install.

## State of this branch

`desktop-host` holds the whole `aorus` host and is not merged into `main`. `aorus` is installed from this
branch and `/etc/nixos` points at this checkout, so stay on it until it is merged. `nix flake check` passes.
`aorus` boots from it: systemd-boot is registered with the firmware, no unit fails, the NVIDIA driver is
loaded and the power limit reads 150 W. `gh` is logged in.

## How the install went

Route A, steps 1 to 8, on 2026-12-19. What differs from a plain run of DEPLOY.md:

- The install ran twice. The first password secret did not hold a hash, so it was replaced (`47c63c8`) and
  step 7 repeated. The boot menu lists two generations: 2 is the default and the right one, nobody can log
  in on 1. It disappears with the first garbage collection that removes old generations.
- The worktree `nix-main-stack` was left out of step 6. Its entry in the repo on `aorus` has been pruned.
- The `gh` login and the Claude Code state were copied, with the commands DEPLOY.md had then. They left the
  bare path `/home/nixos` in `~/.claude.json` and `~/.claude/history.jsonl`, so the prompt history of
  sessions started in the old home directory does not show up. To correct it on `aorus`:
  `sed -i 's|/home/nixos|/home/ricoschouten|g' ~/.claude.json ~/.claude/history.jsonl`

## Still to do from the first boot

These need `sudo`; the commands are in [After the first boot](DEPLOY.md#after-the-first-boot):

1. Back up the LUKS header off the disk.
2. Generate the hardware report, then use it (see the to-do list).

There is no desktop yet: `aorus` boots to a text console. The choice is niri; setting it up is next.

## Reading the old disks

Windows and the WSL install stay on the first drive, untouched. Shut Windows down normally before reading
it from `aorus`. None of this has been run yet.

```sh
sudo mkdir -p /mnt/windows /mnt/wsl
sudo mount -t ntfs3 -o ro /dev/disk/by-id/nvme-eui.002538bb015097c6-part3 /mnt/windows
```

The WSL home is inside a disk image on that drive. The image holds one ext4 filesystem without a partition
table:

```sh
vhdx=$(sudo find /mnt/windows/Users/*/AppData/Local/wsl -name ext4.vhdx)
echo "$vhdx"
sudo modprobe nbd
sudo qemu-nbd --read-only --connect=/dev/nbd0 "$vhdx"
sudo mount -o ro,noload /dev/nbd0 /mnt/wsl
ls /mnt/wsl/home/nixos
```

`find` must print exactly one file. `noload` skips the ext4 journal, so if WSL was not stopped cleanly the
newest files can be old or missing; `sudo dmesg | tail` after the mount shows whether recovery was skipped.
If that happened, or `qemu-nbd` says the image has a log that needs to be replayed, start Windows, run
`wsl --shutdown`, shut Windows down and try again. To let go again:

```sh
sudo umount /mnt/wsl
sudo qemu-nbd --disconnect /dev/nbd0
sudo umount /mnt/windows
```

## Work that is not on GitHub

All branches were pushed on 2026-12-19, before the install: `desktop-host`, `open-iov`, `machien-stack`,
`pack-test`, `visual-mods` and `effortless-structure` (the last two are part of `pack-test`). `main`,
`ladybird` and `mail` were already the same as on `origin`. `main-stack` is a local name for the commit
`main` is on.

Not committed anywhere:

- `stash@{0}`, made on `main-stack`: an untracked `packages/app/`, a Rust program of about 600 lines, with
  changes to `README.md` and `.tack/pins.lock.json`, seven files. It needs a branch and a commit, or a
  decision to drop it. The same files are in the worktree `repos/ricoschouten/nix-main-stack` in the WSL
  home, which was not copied.
- `stash@{1}`, made on `machien-stack`: the removal of the old client and worker files, 12 files.

The copy in DEPLOY.md step 6 brought the branches and the stashes along.

## What stays behind in the WSL home

Not copied by the install. All of it can be reached as described under "Reading the old disks".

| Path in the WSL home | Size | What |
| --- | --- | --- |
| `.local/share/minecraft-server` | 1.7 GB | The Minecraft server's world and settings. **Still has to be copied**; see the to-do list |
| `repos/ricoschouten/nix-main-stack` | small | The worktree with the uncommitted `packages/app/`; the same files are in `stash@{0}` |
| `projects/rari` | 295 MB | A project that is not a git repository |
| `apps/ladybird-2026.49.1` | 437 MB | The Ladybird AppImage of the `ladybird` branch; can be downloaded again |
| `nixos` | small | The old NixOS-WSL configuration, also on GitHub as `nixos-wsl` |
| `key-export` | small | Exported copies of the age key and the signing key; move or delete with care |
| `.atuin`, `.bash_history` | small | Shell history |
| `.ssh` | small | Empty apart from what home-manager puts there |

## Open decisions for aorus

Each is a choice to make, not something to assume:

- Desktop: niri is chosen, not set up. Still to choose with it: a bar, a launcher, a lock screen and how
  to log in; also LACT (GPU tuning by hand) and the VRAM fix for niri on NVIDIA.
- Kernel: zen now; CachyOS was the alternative.
- A sched-ext scheduler (`services.scx-loader`).
- nix-gaming.
- nixos-hardware; the host currently lists its own hardware settings.
- Secure Boot. It is off. Turning it on means lanzaboote, or limine.
- A Windows entry in the systemd-boot menu. For now Windows starts from the firmware's boot menu.

## To do after the install

- Copy the Minecraft server data. The install does not bring it along, and the world exists only in the
  WSL home. With the old disks mounted as described above:

  ```sh
  mkdir -p ~/.local/share
  cp -a /mnt/wsl/home/nixos/.local/share/minecraft-server ~/.local/share/
  ```

  The server reads it from `~/.local/share/minecraft-server`; its
  [README](packages/minecraft-server/pack/README.md#backups) says what to back up.
- Use the hardware report: set `hardware.facter.reportPath` in `modules/hosts/aorus.nix` and remove the
  hand-listed `boot.initrd.availableKernelModules` and `boot.kernelModules`.
- Route C in DEPLOY.md (nixos-anywhere) is not ready: it needs a `passwordFile` for LUKS in the disko
  layout. Deploying to a running `aorus` from another host needs sshd, an authorised key and the SSH host
  keys in `/persist`.
- `open-iov`: the `vgpu_rs` kernel module refuses cards older than Turing, such as the GTX 1050 Ti (the
  NixOS module does not check this), so it is not wired into any host. Look at it again now that `aorus` runs on bare metal. Still open there: `vgpu-rs-ctl` looks for
  firmware in `/lib/firmware`, which NixOS does not have.
- The remote branch `claude/focused-mendel-uffjwu` holds only `PLAN.md` (two commits), the plan `open-iov`
  started from; `open-iov` does not contain those commits. Read it with
  `git show origin/claude/focused-mendel-uffjwu:PLAN.md`, keep what is still needed in
  `packages/vgpu-rs/README.md`, then delete the branch.
- Merge `desktop-host` into `main` when it has proven itself.
