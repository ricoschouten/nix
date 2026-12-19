{ inputs, config, ... }:
let
  modules = config.flake.modules;
in
{
  flake.modules.nixos.aorus =
    { config, pkgs, ... }:
    let
      btrfsOptions = [
        "compress=zstd"
        "noatime"
      ];
    in
    {
      imports = [
        inputs.srvos.nixosModules.desktop
        inputs.srvos.nixosModules.mixins-systemd-boot
        inputs.srvos.nixosModules.mixins-terminfo
        inputs.disko.nixosModules.default
        inputs.agenix.nixosModules.default
      ];

      networking.hostName = "aorus";
      time.timeZone = "CET";
      networking.useNetworkd = false;
      networking.networkmanager.enable = true;
      systemd.services.systemd-resolved.enable = false;

      boot.loader.efi.canTouchEfiVariables = true;
      boot.loader.systemd-boot.bootCounting.enable = true;

      boot.initrd.availableKernelModules = [
        "nvme"
        "xhci_pci"
        "ahci"
        "usbhid"
        "usb_storage"
        "sd_mod"
      ];
      boot.kernelModules = [ "kvm-intel" ];
      hardware.enableRedistributableFirmware = true;
      hardware.cpu.intel.updateMicrocode = true;

      disko.devices.disk.main = {
        type = "disk";
        device = "/dev/disk/by-id/nvme-eui.002538bb015097d5";
        content = {
          type = "gpt";
          partitions = {
            boot = {
              size = "2G";
              type = "EF00";
              content = {
                type = "filesystem";
                format = "vfat";
                mountpoint = "/boot";
                mountOptions = [ "umask=0077" ];
              };
            };
            root = {
              size = "100%";
              content = {
                type = "luks";
                name = "cryptroot";
                settings = {
                  allowDiscards = true;
                  bypassWorkqueues = true;
                };
                content = {
                  type = "btrfs";
                  extraArgs = [ "-f" ];
                  subvolumes = {
                    "/root" = {
                      mountpoint = "/";
                      mountOptions = btrfsOptions;
                    };
                    "/home" = {
                      mountpoint = "/home";
                      mountOptions = btrfsOptions;
                    };
                    "/nix" = {
                      mountpoint = "/nix";
                      mountOptions = btrfsOptions;
                    };
                    "/persist" = {
                      mountpoint = "/persist";
                      mountOptions = btrfsOptions;
                    };
                  };
                };
              };
            };
          };
        };
      };

      fileSystems."/home".neededForBoot = true;

      preservation.preserveAt."/persist".directories = [
        "/etc/NetworkManager/system-connections"
        "/var/lib/NetworkManager"
      ];

      age.identityPaths = [ "/home/ricoschouten/.config/age/keys.txt" ];
      age.secrets.ricoschouten-password.file = ../../secrets/ricoschouten-password.age;

      users.mutableUsers = false;
      users.users.ricoschouten = {
        isNormalUser = true;
        uid = 1000;
        extraGroups = [
          "wheel"
          "networkmanager"
          "gamemode"
        ];
        hashedPasswordFile = config.age.secrets.ricoschouten-password.path;
      };

      systemd.tmpfiles.rules = [ "L+ /etc/nixos - - - - /home/ricoschouten/repos/ricoschouten/nix" ];

      environment.systemPackages = [ pkgs.qemu-utils ];

      home-manager.users.ricoschouten.imports = [
        modules.homeManager.base
        modules.homeManager.nixos
      ];

      system.stateVersion = "26.11";
    };

  flake.nixosConfigurations.aorus = inputs.nixpkgs.lib.nixosSystem {
    system = "x86_64-linux";
    modules = [
      modules.nixos.base
      modules.nixos.nvidia-pascal
      modules.nixos.gtx-1050-ti-power-limit
      modules.nixos.performance
      modules.nixos.ephemeral-root
      modules.nixos.aorus
    ];
  };
}
