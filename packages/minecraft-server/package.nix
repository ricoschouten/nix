{
  lib,
  stdenv,
  symlinkJoin,
  writeShellApplication,
  coreutils,
  gnugrep,
  gnused,
  jq,
  lnav,
  mcrcon,
  procps,
  fabricServers,
  jdk25_headless,
  openssl,
  packwiz-installer,
  packwiz-installer-bootstrap,
}:
let
  pack = fromTOML (builtins.readFile ./pack/pack.toml);
  fabric =
    fabricServers."fabric-${builtins.replaceStrings [ "." ] [ "_" ] pack.versions.minecraft}".override
      {
        loaderVersion = pack.versions.fabric;
        jre_headless = jdk25_headless;
      };
  substitutions = {
    "@pack@" = "${./pack}";
    "@log4j@" = "${./log4j2.xml}";
    "@lnav@" = "${./lnav}";
    "@dashboard@" = "${./dashboard.tml}";
    "@installer@" = "${packwiz-installer}";
    "@bootstrap@" = "${packwiz-installer-bootstrap}";
    "@libraries@" = lib.optionalString stdenv.hostPlatform.isLinux (
      lib.makeLibraryPath [
        openssl
        stdenv.cc.cc.lib
      ]
    );
    "@server@" = lib.getExe fabric;
  };
  app =
    name: runtimeInputs: extra:
    let
      all = substitutions // extra;
    in
    writeShellApplication {
      inherit name runtimeInputs;
      text = builtins.replaceStrings (builtins.attrNames all) (builtins.attrValues all) (
        builtins.readFile ./${name}.sh
      );
    };
  server = app "minecraft-server" [
    coreutils
    gnugrep
    gnused
    jdk25_headless
  ] { };
in
symlinkJoin {
  name = "minecraft-server";
  paths = [
    server
    (app "minecraft-rcon" [
      gnused
      mcrcon
    ] { })
    (app "minecraft-logs" [ lnav ] { })
    (app "minecraft-dashboard" [
      coreutils
      gnugrep
      gnused
      jq
      mcrcon
      procps
    ] { "@start@" = lib.getExe server; })
  ];
  meta.mainProgram = "minecraft-server";
}
