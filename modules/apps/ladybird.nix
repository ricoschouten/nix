{
  flake.modules.nixos.ladybird =
    { pkgs, ... }:
    {
      programs.nix-ld.libraries = [
        pkgs.libglvnd
        pkgs.mesa
        pkgs.libdrm
        pkgs.libgpg-error
        pkgs.wayland
        pkgs.libx11
        pkgs.libxcb
        pkgs.pipewire
      ];

      environment.variables.XKB_CONFIG_ROOT = "${pkgs.xkeyboard-config}/share/X11/xkb";

      fonts.packages = [
        pkgs.dejavu_fonts
        pkgs.liberation_ttf
      ];
    };
}
