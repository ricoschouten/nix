{
  flake.modules.nixos.celld =
    { lib, pkgs, ... }:
    let
      project = "/var/lib/celld/example";
    in
    {
      environment.systemPackages = [ pkgs.celld ];

      systemd.services.celld = {
        description = "celld running the example Worker project";
        wantedBy = [ "multi-user.target" ];
        after = [ "network.target" ];
        environment = {
          CELLD_OTEL = "0";
          NO_COLOR = "1";
          HOME = "/var/lib/celld";
        };
        serviceConfig = {
          DynamicUser = true;
          StateDirectory = "celld";
          WorkingDirectory = "/var/lib/celld";
          ExecStartPre = "${pkgs.coreutils}/bin/cp -rT --no-preserve=mode ${pkgs.celld.example} ${project}";
          ExecStart = "${lib.getExe pkgs.celld} dev --no-watch --port 8482 ${project}";
          Restart = "on-failure";
          RestartSec = 5;
        };
      };
    };
}
