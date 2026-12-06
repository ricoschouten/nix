{
  lib,
  stdenv,
  autoPatchelfHook,
  makeWrapper,
  esbuild,
  celld-releases,
}:
let
  system = stdenv.hostPlatform.system;
in
stdenv.mkDerivation {
  pname = "celld";
  inherit (celld-releases) version;

  src = celld-releases.${system} or (throw "celld has no release binary for ${system}");

  dontUnpack = true;
  dontStrip = true;

  nativeBuildInputs = [ makeWrapper ] ++ lib.optional stdenv.hostPlatform.isLinux autoPatchelfHook;
  buildInputs = lib.optional stdenv.hostPlatform.isLinux stdenv.cc.cc.lib;

  installPhase = ''
    runHook preInstall
    install -d $out/bin
    gunzip -c $src > $out/bin/celld
    chmod +x $out/bin/celld
    wrapProgram $out/bin/celld --suffix PATH : ${lib.makeBinPath [ esbuild ]}
    runHook postInstall
  '';

  passthru.example = ./example;

  meta = {
    description = "Self-hosted Cloudflare Workers and Durable Objects";
    homepage = "https://github.com/denoland/celld";
    license = lib.licenses.asl20;
    sourceProvenance = [ lib.sourceTypes.binaryNativeCode ];
    platforms = [
      "x86_64-linux"
      "aarch64-linux"
      "aarch64-darwin"
    ];
    mainProgram = "celld";
  };
}
