{
  flake.modules.nixos.wsl =
    { pkgs, ... }:
    {
      nixpkgs.config.allowUnfree = true;

      nix.settings.experimental-features = [
        "nix-command"
        "flakes"
        "pipe-operators"
      ];

      programs.nix-ld.enable = true;

      systemd.tmpfiles.rules = [
        "A+ /etc/nixos - - - - d:group:wheel:rwx,group:wheel:rwx"
      ];

      programs.git = {
        enable = true;
        config.safe.directory = [ "/etc/nixos" ];
      };

      environment.systemPackages = [
        pkgs.coreutils
        pkgs.wget
        pkgs.nixd
        pkgs.nixfmt
        pkgs.clang
        pkgs.lldb
        pkgs.rustup
        pkgs.tombi
      ];
    };
}
