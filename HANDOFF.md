# Handoff: picking up on aorus

Notes for the first sessions on the bare-metal install. Written on 2026-12-19 in WSL on the same PC, before
the install. This file is temporary: once everything in it is done or moved elsewhere, delete it.

Installing is in [DEPLOY.md](DEPLOY.md); this file holds what is not part of the install.

## State of this branch

`desktop-host` holds the whole `aorus` host and is not merged into `main`. `aorus` is installed from this
branch and `/etc/nixos` points at this checkout, so stay on it until it is merged. `nix flake check` passes.
Nothing on it has run on the real machine before the install.

## First things on aorus

1. Finish [After the first boot](DEPLOY.md#after-the-first-boot): the switch with `--install-bootloader`,
   the LUKS header backup, the GPU checks and the hardware report.
2. `gh auth status`. If the login did not come along, `gh auth login`; `git push` uses it.
3. `git -C ~/repos/ricoschouten/nix worktree repair ~/repos/ricoschouten/nix-main-stack`, unless that
   worktree was left out of step 6.
4. Push what is only local (see below), so the work no longer depends on one disk.
5. There is no desktop yet: `aorus` boots to a text console. Choosing one is the first open decision.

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

Compared with `origin` as fetched on 2026-12-19. Check again with `git fetch` and
`git branch -vv` before relying on this table.

| Branch | Not pushed | What it is |
| --- | --- | --- |
| `desktop-host` | everything | The `aorus` host, DEPLOY.md and this file |
| `open-iov` | everything | The `vgpu-rs` package and module; parked, see below |
| `machien-stack` | 6 commits | The client rewritten in Solid; `origin` ends at the old handoff commit |
| `pack-test` | everything | The hantverk pack with all additions merged for testing |
| `visual-mods` | everything | Part of `pack-test` |
| `effortless-structure` | everything | Part of `pack-test` |

`main`, `ladybird` and `mail` are the same as on `origin`. `main-stack` is a local name for the commit
`main` is on.

```sh
git push -u origin desktop-host open-iov pack-test visual-mods effortless-structure
git push origin machien-stack
```

Not committed anywhere:

- The worktree `~/repos/ricoschouten/nix-main-stack` (detached at `main`): an untracked `packages/app/`, a
  Rust program of about 600 lines, with changes to `README.md` and `.tack/pins.lock.json`. It needs a
  branch and a commit, or a decision to drop it.
- `stash@{0}`, made on `main-stack`: the same seven files, identical to that worktree. It is a duplicate;
  drop it once the worktree's work is committed.
- `stash@{1}`, made on `machien-stack`: the removal of the old client and worker files, 12 files.

The copy in DEPLOY.md step 6 brings the branches, the stashes and the worktree along.

## What stays behind in the WSL home

Not copied by the install. All of it can be reached as described under "Reading the old disks".

| Path in the WSL home | Size | What |
| --- | --- | --- |
| `.local/share/minecraft-server` | 1.7 GB | The Minecraft server's world and settings. **Still has to be copied**; see the to-do list |
| `projects/rari` | 295 MB | A project that is not a git repository |
| `apps/ladybird-2026.49.1` | 437 MB | The Ladybird AppImage of the `ladybird` branch; can be downloaded again |
| `nixos` | small | The old NixOS-WSL configuration, also on GitHub as `nixos-wsl` |
| `key-export` | small | Exported copies of the age key and the signing key; move or delete with care |
| `.atuin`, `.bash_history` | small | Shell history |
| `.ssh` | small | Empty apart from what home-manager puts there |

## Open decisions for aorus

Each is a choice to make, not something to assume:

- Desktop or compositor. LACT (GPU tuning by hand) and the VRAM fix for niri depend on it.
- Kernel: zen now; CachyOS was the alternative.
- A sched-ext scheduler (`services.scx-loader`).
- nix-gaming.
- nixos-hardware; the host currently lists its own hardware settings.
- Secure Boot. It is off. Turning it on means lanzaboote, or limine.
- A Windows entry in the systemd-boot menu. For now Windows starts from the firmware's boot menu.
- `CLAUDE.md`: rules 14 and 16 name only `wsl` and `mba`; the branch list lacks `desktop-host`, `open-iov`
  and the pack branches, and still points at the removed `HANDOFF.md` of `machien-stack`.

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
- `.vscode/settings.json` loads the flake from `/home/nixos/repos/ricoschouten/nix` and takes its options
  from `wsl`. That path does not exist on `aorus`, so nixd in VS Code gets nothing there until it is
  changed. Neovim already follows the current host, and `aorus` has no VS Code yet.
- `open-iov`: the `vgpu_rs` kernel module refuses cards older than Turing, such as the GTX 1050 Ti (the
  NixOS module does not check this), so it is not wired into any host. Look at it again now that `aorus` runs on bare metal. Still open there: `vgpu-rs-ctl` looks for
  firmware in `/lib/firmware`, which NixOS does not have.
- The remote branch `claude/focused-mendel-uffjwu` holds only `PLAN.md` (two commits), the plan `open-iov`
  started from; `open-iov` does not contain those commits. Read it with
  `git show origin/claude/focused-mendel-uffjwu:PLAN.md`, keep what is still needed in
  `packages/vgpu-rs/README.md`, then delete the branch.
- Merge `desktop-host` into `main` when it has proven itself.
