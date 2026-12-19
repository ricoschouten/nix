{ inputs, ... }:
{
  flake.modules.nixos.ephemeral-root =
    { config, utils, ... }:
    let
      device = config.fileSystems."/".device;
      deviceUnit = "${utils.escapeSystemdPath device}.device";
    in
    {
      imports = [ inputs.preservation.nixosModules.default ];

      boot.initrd.systemd.services.wipe-root = {
        unitConfig.DefaultDependencies = false;
        serviceConfig.Type = "oneshot";
        wantedBy = [ "initrd.target" ];
        before = [ "sysroot.mount" ];
        requires = [ deviceUnit ];
        after = [
          deviceUnit
          "local-fs-pre.target"
        ];
        script = ''
          mkdir /btrfs_tmp
          mount -t btrfs -o subvol=/ ${device} /btrfs_tmp
          trap 'umount /btrfs_tmp' EXIT
          if [[ -e /btrfs_tmp/root ]]; then
              mkdir -p /btrfs_tmp/old_roots
              timestamp=$(date --date="@$(stat -c %Y /btrfs_tmp/root)" "+%Y-%m-%-d_%H:%M:%S")
              mv /btrfs_tmp/root "/btrfs_tmp/old_roots/$timestamp"
          fi
          btrfs subvolume create /btrfs_tmp/root
          for i in $(find /btrfs_tmp/old_roots/ -mindepth 1 -maxdepth 1 -mtime +30); do
              btrfs subvolume delete --recursive "$i" || true
          done
        '';
      };

      fileSystems."/persist".neededForBoot = true;

      preservation = {
        enable = true;
        preserveAt."/persist" = {
          directories = [
            {
              directory = "/var/lib/nixos";
              inInitrd = true;
            }
            "/var/lib/systemd/coredump"
            "/var/lib/systemd/timers"
            "/var/log"
          ];
          files = [
            {
              file = "/etc/machine-id";
              inInitrd = true;
            }
          ];
        };
      };

      systemd.suppressedSystemUnits = [ "systemd-machine-id-commit.service" ];
    };
}
