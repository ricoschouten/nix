{
  flake.modules.nixos.nvidia-pascal =
    { config, ... }:
    {
      services.xserver.videoDrivers = [ "nvidia" ];
      hardware.graphics.enable = true;
      boot.kernelModules = [
        "nvidia"
        "nvidia_modeset"
        "nvidia_drm"
      ];
      hardware.nvidia = {
        open = false;
        gsp.enable = false;
        modesetting.enable = true;
        nvidiaPersistenced = true;
        package = config.boot.kernelPackages.nvidiaPackages.legacy_580;
      };
    };

  flake.modules.nixos.gtx-1050-ti-power-limit =
    { config, ... }:
    {
      systemd.services.nvidia-power-limit = {
        wantedBy = [ "multi-user.target" ];
        after = [ "nvidia-persistenced.service" ];
        serviceConfig = {
          Type = "oneshot";
          ExecStart = "${config.hardware.nvidia.package.bin}/bin/nvidia-smi -pl 150";
        };
      };
    };
}
