{
  flake.modules.nixos.vgpu-rs =
    {
      config,
      lib,
      pkgs,
      ...
    }:
    let
      package = pkgs.vgpu-rs.override { linuxPackages = config.boot.kernelPackages; };
    in
    {
      options.hardware.vgpu-rs.iommu = lib.mkOption {
        type = lib.types.enum [
          "intel"
          "amd"
        ];
        description = "The CPU vendor whose IOMMU is turned on in translation mode.";
      };

      config = {
        assertions = [
          {
            assertion = lib.versionAtLeast config.boot.kernelPackages.kernel.version "6.13";
            message = "vgpu_rs needs Linux 6.13 or newer.";
          }
          {
            assertion = !lib.elem "iommu=pt" config.boot.kernelParams;
            message = "vgpu_rs needs the IOMMU in translation mode; remove iommu=pt.";
          }
        ];

        boot.extraModulePackages = [ package ];
        boot.kernelParams = [ "${config.hardware.vgpu-rs.iommu}_iommu=on" ];
        boot.kernelModules = [
          "vfio"
          "vfio_iommu_type1"
          "mdev"
        ];
        boot.blacklistedKernelModules = [
          "nouveau"
          "nova_core"
          "nvidia"
          "nvidia_drm"
          "nvidia_modeset"
          "nvidia_uvm"
        ];

        hardware.enableRedistributableFirmware = true;

        environment.systemPackages = [ package ];
      };
    };
}
