{
  flake.modules.nixos.performance =
    { pkgs, ... }:
    {
      boot.kernelPackages = pkgs.linuxPackages_zen;
      hardware.cpu.intel.updateMicrocode = true;
      powerManagement.cpuFreqGovernor = "performance";
      programs.gamemode.enable = true;
      zramSwap.enable = true;

      boot.kernel.sysctl = {
        "vm.swappiness" = 180;
        "vm.page-cluster" = 0;
      };

      systemd.oomd = {
        enableRootSlice = true;
        enableUserSlices = true;
      };
    };
}
