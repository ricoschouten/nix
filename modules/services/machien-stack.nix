{
  flake.modules.nixos.machien-stack =
    { lib, pkgs, ... }:
    let
      project = "/var/lib/machien-stack/app";
    in
    {
      systemd.services.machien-stack = {
        description = "machien-stack on celld";
        wantedBy = [ "multi-user.target" ];
        after = [ "network.target" ];
        environment = {
          CELLD_OTEL = "0";
          NO_COLOR = "1";
          HOME = "/var/lib/machien-stack";
        };
        serviceConfig = {
          DynamicUser = true;
          StateDirectory = "machien-stack";
          WorkingDirectory = "/var/lib/machien-stack";
          ExecStartPre = "${pkgs.coreutils}/bin/cp -rT --no-preserve=mode ${pkgs.machien-stack} ${project}";
          ExecStart = "${lib.getExe pkgs.celld} dev --no-watch --port 8483 ${project}";
          Restart = "on-failure";
          RestartSec = 5;
        };
      };
    };
}
