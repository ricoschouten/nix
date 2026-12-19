# Deploying aorus

How to put NixOS on the desktop PC (`aorus`). It goes on the second NVMe drive; Windows stays on the first.
The disk layout, the emptied root and the secrets are described in the [README](README.md).

Three routes. `aorus` was installed with route A on 2026-12-19; the others have not been run.

| Route | From | State |
| --- | --- | --- |
| [A](#a-from-wsl-on-the-same-machine) | WSL on the PC itself, onto the drive attached to WSL | Steps 1 to 8 ran on 2026-12-19 |
| [B](#b-from-the-nixos-installer-usb) | The NixOS installer USB, at the PC | Standard disko install; untested |
| [C](#c-with-nixos-anywhere-from-another-host) | Any other NixOS or nix-darwin host, over SSH | Needs changes first; see the section |

## Before any route

- Have the LUKS passphrase chosen. It is typed twice while formatting, and in US keyboard layout at every boot.
- Know the login password, the one hashed in `secrets/ricoschouten-password.age`. It is not the LUKS
  passphrase. It is typed in US keyboard layout on the console, and again for `sudo`.
- Have the age key, `~/.config/age/keys.txt`. It must be on the new `/home` before the first boot: the login
  password is decrypted with it, users are immutable and root has no password.
- In Windows, the hardware clock must be in UTC so both systems agree on the time. It already is on this
  PC; after a Windows reinstall, set it again from an elevated prompt:

  ```
  reg add "HKLM\SYSTEM\CurrentControlSet\Control\TimeZoneInformation" /v RealTimeIsUniversal /t REG_DWORD /d 1 /f
  ```

- The two drives are the same model. The config names the target by its id,
  `/dev/disk/by-id/nvme-eui.002538bb015097d5`; the Windows drive ends in `97c6`. The formatting script lists
  the device it will erase and asks for `yes`. Read that line. In route A it is only the `/dev/sdX` name
  typed in step 2, so the size check in step 5 is what ties it to the drive.

## A. From WSL on the same machine

Windows attaches the empty drive to WSL, and NixOS-WSL partitions it and installs onto it. WSL cannot see
EFI variables, so the boot loader is only copied to the drive; the firmware entry is registered after the
first boot, with `nixos switch --install-bootloader`.

1. In an elevated PowerShell, find the target's number and attach it. The target is the disk whose
   SerialNumber reads `0025_38BB_0150_97D5.` (number 1 when this was written); the Windows drive ends in
   `97C6` and cannot be attached while Windows runs from it. Put the target's number in place of `<n>`.

   ```
   Get-Disk | Select Number, FriendlyName, SerialNumber, Size
   ```

   ```
   wsl --mount \\.\PHYSICALDRIVE<n> --bare
   ```

   The drive stays attached only while WSL runs. Keep a WSL shell open until step 8 and do not run
   `wsl --shutdown`; if WSL restarts, start again at step 1.

2. In WSL, find the device. It is the 931.5G disk, with one 16M partition left by Windows; the 1T disks are
   WSL's own.

   ```sh
   lsblk -o NAME,SIZE,MODEL,SERIAL,FSTYPE
   export DISK=/dev/sdX
   ```

3. Load the kernel modules for LUKS and btrfs. It prints nothing;
   `grep -E '^(dm_crypt|btrfs) ' /proc/modules` must then show both.

   ```sh
   sudo "$(nix build --no-link --print-out-paths nixpkgs#kmod.out)/bin/modprobe" -d / -a dm_crypt btrfs
   ```

4. Build the system and the formatting script before touching the drive. The override points disko at
   the WSL device, mounts under `/aorus` (`/mnt` holds the Windows drives in WSL) and keeps the boot loader
   from writing EFI variables. Run it on the branch that has the host (`desktop-host` until it is merged),
   with a clean working tree, so the system that is installed and the repo that is copied in step 6 match.

   ```sh
   cd ~/repos/ricoschouten/nix
   build='((builtins.getFlake "git+file://'"$PWD"'").nixosConfigurations.aorus.extendModules { modules = [ ({ lib, ... }: { disko.devices.disk.main.device = lib.mkForce (builtins.getEnv "DISK"); disko.rootMountPoint = "/aorus"; boot.loader.efi.canTouchEfiVariables = lib.mkForce false; }) ]; }).config.system.build'
   nix build --impure --expr "$build.toplevel" -o /tmp/aorus-system
   nix build --impure --expr "$build.destroyFormatMount" -o /tmp/aorus-disko
   ```

5. Partition, format and mount. The first lines show the drive and refuse to continue unless the script
   was built for `$DISK` and `$DISK` is exactly the size of the Samsung drive (1000204886016 bytes; WSL's
   own disks are not). The script then names the device, asks for `yes`, and asks for the LUKS passphrase
   twice. `DM_DISABLE_UDEV=1` is needed because udev in NixOS-WSL runs without the device-mapper rules;
   without it `cryptsetup` waits forever.

   ```sh
   lsblk -o NAME,SIZE,MODEL,SERIAL,FSTYPE,MOUNTPOINTS "$DISK"
   if grep -q "for dev in $DISK;" /tmp/aorus-disko/bin/disko-destroy-format-mount &&
     [ "$(lsblk -bdno SIZE "$DISK")" = 1000204886016 ]; then
     sudo env DM_DISABLE_UDEV=1 /tmp/aorus-disko/bin/disko-destroy-format-mount
   else
     echo "refusing: $DISK is not the Samsung drive, or the script was built for another device"
   fi
   findmnt -R /aorus
   ```

6. Put the age key, the repo and the user's tool state on the new `/home`, owned by the user (uid 1000,
   gid 100, the same ids as the WSL user). The repo is copied, not cloned, so local branches, stashes and
   the GitHub remote come along. The last line copies the linked worktree `nix-main-stack`; leave it out if
   `git worktree list` shows only one line. Until the repair after the first boot, git in the copied
   worktree still reads the WSL repo.

   ```sh
   sudo install -d -m 700 -o 1000 -g 100 /aorus/home/ricoschouten
   sudo install -d -m 755 -o 1000 -g 100 /aorus/home/ricoschouten/.config
   sudo install -d -m 700 -o 1000 -g 100 /aorus/home/ricoschouten/.config/age
   sudo install -m 600 -o 1000 -g 100 ~/.config/age/keys.txt /aorus/home/ricoschouten/.config/age/keys.txt
   mkdir -p /aorus/home/ricoschouten/repos/ricoschouten
   cp -a ~/repos/ricoschouten/nix /aorus/home/ricoschouten/repos/ricoschouten/
   cp -a ~/repos/ricoschouten/nix-main-stack /aorus/home/ricoschouten/repos/ricoschouten/
   ```

   Optional: the GitHub login of `gh`, and the Claude Code state (login, settings, plugins, user-level
   skills, memory and session history). Claude Code files its projects under the path of the checkout, which starts with
   `/home/ricoschouten` on `aorus`, so the folders are renamed and the stored paths rewritten. The block
   starts clean, so it can be run again.

   ```sh
   new=/aorus/home/ricoschouten
   rm -rf "$new/.config/gh" "$new/.claude" "$new/.claude.json" "$new/.agents"
   cp -a ~/.config/gh "$new/.config/"
   cp -a ~/.claude ~/.claude.json ~/.agents "$new/"
   for d in "$new"/.claude/projects/-home-nixos*; do
     mv "$d" "${d%/*}/-home-ricoschouten${d##*/-home-nixos}"
   done
   sed -i 's|/home/nixos|/home/ricoschouten|g' "$new/.claude.json" "$new/.claude/history.jsonl" \
     "$new/.claude/plugins/installed_plugins.json" "$new/.claude/plugins/known_marketplaces.json"
   ```

7. Install, and check that the password hash was decrypted. The check must print `hash set`. If it prints
   `NO HASH`, nothing or an error, do not reboot: fix the key or the secret and run the install again.
   When the `[agenix]` lines of the install show no error, the key is right and the secret does not hold a
   hash. Replace it as the [README](README.md#secrets) describes, commit, repeat the first build of step 4,
   copy the repo again (remove the copy first) and run this step again. The boot menu then lists two
   generations; the older one still has the bad secret.

   ```sh
   sudo nixos-install --root /aorus --system "$(readlink -f /tmp/aorus-system)" --no-root-passwd --no-channel-copy
   sudo awk -F: '$1=="ricoschouten"{print ($2 ~ /^\$/) ? "hash set" : "NO HASH"}' /aorus/etc/shadow
   ```

8. Unmount, close the LUKS container and detach the drive (the last line in the elevated PowerShell).

   ```sh
   sudo umount -R /aorus
   sudo env DM_DISABLE_UDEV=1 "$(nix build --no-link --print-out-paths nixpkgs#cryptsetup.bin)/bin/cryptsetup" close cryptroot
   ```

   ```
   wsl --unmount \\.\PHYSICALDRIVE<n>
   ```

9. Reboot, open the firmware's boot menu (F12) and pick the second Samsung drive. Then continue with
   [After the first boot](#after-the-first-boot).

## B. From the NixOS installer USB

For when WSL is not an option. Boot the minimal NixOS ISO on the PC. The repo and the age key have to get
onto the installer, and the installer needs network (`nmtui` for Wi-Fi). Bring the repo as a tar file on
the USB stick (`tar -C ~/repos/ricoschouten -cf nix.tar nix`; a FAT stick cannot hold its symlink as loose
files), or clone it once the branch is pushed: `git clone -b desktop-host https://github.com/ricoschouten/nix`.

```sh
sudo -i
ls -l /dev/disk/by-id/ | grep nvme-eui
lsblk -o NAME,SIZE,MODEL,SERIAL,FSTYPE,PARTLABEL
```

Check before going on. The Windows drive (`...97c6`) must show four partitions: EFI, Microsoft reserved,
the large NTFS one and recovery. The target (`...97d5`) must show only one 16M partition labelled
"Microsoft reserved partition" with no file system; Windows puts it on an empty GPT disk and it holds no
data. If the target shows anything else, or the `...97d5` link does not exist, stop and correct `device` in
`modules/hosts/aorus.nix` first.

```sh
cd /path/to/nix
nix --extra-experimental-features 'nix-command flakes' build \
  .#nixosConfigurations.aorus.config.system.build.destroyFormatMount -o /tmp/aorus-disko
/tmp/aorus-disko/bin/disko-destroy-format-mount

install -d -m 700 -o 1000 -g 100 /mnt/home/ricoschouten
install -d -m 755 -o 1000 -g 100 /mnt/home/ricoschouten/.config
install -d -m 700 -o 1000 -g 100 /mnt/home/ricoschouten/.config/age
install -m 600 -o 1000 -g 100 /path/to/keys.txt /mnt/home/ricoschouten/.config/age/keys.txt
install -d -o 1000 -g 100 /mnt/home/ricoschouten/repos /mnt/home/ricoschouten/repos/ricoschouten
cp -a /path/to/nix /mnt/home/ricoschouten/repos/ricoschouten/nix
chown -R 1000:100 /mnt/home/ricoschouten/repos

nixos-install --flake .#aorus --no-root-passwd --no-channel-copy \
  --option extra-substituters https://cache.manic.systems \
  --option extra-trusted-public-keys 'cache.manic.systems-1:s6OZanN8Us8vRi0jVivP3qlMn0cYHBjBALKrNe5nH8s='
awk -F: '$1=="ricoschouten"{print ($2 ~ /^\$/) ? "hash set" : "NO HASH"}' /mnt/etc/shadow
```

The last command must print `hash set`. If it prints `NO HASH`, nothing or an error, do not reboot: fix the
key or the secret and run `nixos-install` again. Then `reboot` and remove the USB stick. Here the boot
loader registers itself in the firmware, so NixOS becomes the default entry.

## C. With nixos-anywhere from another host

[nixos-anywhere](https://github.com/nix-community/nixos-anywhere) runs on another machine and installs over
SSH, the way it would on a VPS. On this PC the target still has to boot the installer USB first, because
there is no Linux on it to start from. It works from any NixOS or nix-darwin host, WSL included, on wired
or wireless network, as long as the target is reachable over SSH; on Wi-Fi the installer has to be
connected by hand first. On the installer, set a password first (`passwd`), then use `nixos@<ip>` as the
target. From the Mac the system is built on the target, because the Mac cannot build x86_64-linux.

Not ready yet. Before it can be used:

- The LUKS passphrase is asked on a terminal. nixos-anywhere needs it from a file instead: a
  `passwordFile` in the disko layout, uploaded with `--disk-encryption-keys`.
- The formatting script it runs does not ask for confirmation, so the drive id has to be proven first
  (routes A and B show it).
- The age key goes along with `--extra-files <dir> --chown /home/ricoschouten 1000:100`, where `<dir>`
  holds `home/ricoschouten/.config/age/keys.txt` with the directories at mode 700 and the file at 600.
- `--generate-hardware-config nixos-facter <path>` writes the hardware report into the checkout; the host
  has to read it through `hardware.facter.reportPath`.

Updating a running `aorus` from another host (`nixos-rebuild --target-host`) is a separate matter: it
needs sshd on `aorus`, a declared authorised key and the SSH host keys kept in `/persist`, and none of that
is configured.

## After the first boot

Log in as `ricoschouten` with the login password, not the LUKS passphrase. The repo is in `~/repos/ricoschouten/nix`, and `/etc/nixos` points at it. The
first switch downloads the pinned inputs, so the network must be up: wired works by itself, for Wi-Fi run
`nmtui` first.

```sh
systemctl --failed
nixos switch --install-bootloader   # after route A
nixos switch                        # after route B or C
```

After route A the boot loader is on the drive but the firmware does not know it. `--install-bootloader`
runs `bootctl install`, which registers "Linux Boot Manager" and puts it first in the boot order; a plain
`nixos switch` does not. Check with `bootctl status`. Windows stays available from the firmware's boot menu.

Then:

- Back up the LUKS header off the disk:
  `sudo cryptsetup luksHeaderBackup /dev/disk/by-partlabel/disk-main-root --header-backup-file <file>`
- If the linked worktree was copied along, point it and the repo at each other again (their paths still
  say `/home/nixos`), and check with `git worktree list`:
  `git -C ~/repos/ricoschouten/nix worktree repair ~/repos/ricoschouten/nix-main-stack`
- Check the GPU: `lsmod | grep nvidia_drm` and `nvidia-smi -q -d POWER` (the limit should read 150 W).
- The hardware report `modules/hosts/aorus-facter.json` tells NixOS which kernel modules and drivers the
  machine needs; `modules/hosts/aorus.nix` reads it through `hardware.facter.reportPath`. Generate it again
  after changing hardware. The repo is public, so replace the drive and monitor serial numbers in it with
  `redacted` before committing:

  ```sh
  cd ~/repos/ricoschouten/nix
  sudo nix run nixpkgs#nixos-facter -- -o modules/hosts/aorus-facter.json
  sudo chown ricoschouten:users modules/hosts/aorus-facter.json
  git add modules/hosts/aorus-facter.json
  ```

If nobody can log in: press `e` on the entry in the systemd-boot menu, add `systemd.debug_shell`, boot,
enter the LUKS passphrase and switch to tty9 (Ctrl+Alt+F9) for a root shell. Restore the key or the secret,
then reboot.
