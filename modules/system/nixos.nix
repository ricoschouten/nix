{ inputs, config, ... }:
{
  flake.modules.nixos.base =
    { pkgs, ... }:
    {
      imports = [
        config.flake.modules.generic.base
        inputs.home-manager.nixosModules.home-manager
      ];

      nix.settings = {
        experimental-features = [
          "nix-command"
          "flakes"
          "pipe-operators"
        ];
        extra-substituters = [ "https://cache.manic.systems" ];
        extra-trusted-public-keys = [
          "cache.manic.systems-1:s6OZanN8Us8vRi0jVivP3qlMn0cYHBjBALKrNe5nH8s="
        ];
      };

      programs.nix-ld.enable = true;

      programs.git.enable = true;

      environment.systemPackages = [
        pkgs.coreutils
        pkgs.wget
        pkgs.nixd
        pkgs.nixfmt
        pkgs.clang
        pkgs.lldb
        pkgs.rustup
        pkgs.tombi
        pkgs.nixos-cli
      ];
    };
}
