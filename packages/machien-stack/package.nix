{
  lib,
  stdenv,
  stdenvNoCC,
  autoPatchelfHook,
  bun,
}:
let
  src = lib.fileset.toSource {
    root = ./.;
    fileset = lib.fileset.unions [
      ./package.json
      ./bun.lock
      ./wrangler.json
      ./vite.config.ts
      ./tsconfig.json
      ./index.html
      ./src
      ./scripts
    ];
  };

  hashes = {
    x86_64-linux = "sha256-pKeOu7nYjNaMt3vtPeMy0v1h0c7LT9aDVGRYzzdjmqY=";
  };

  node_modules = stdenvNoCC.mkDerivation {
    pname = "machien-stack-node_modules";
    version = "0";
    inherit src;
    nativeBuildInputs = [ bun ];
    dontConfigure = true;
    buildPhase = ''
      runHook preBuild
      export HOME=$TMPDIR
      bun install --frozen-lockfile --ignore-scripts --no-progress
      rm -rf node_modules/.cache
      runHook postBuild
    '';
    installPhase = ''
      runHook preInstall
      mv node_modules $out
      runHook postInstall
    '';
    dontFixup = true;
    outputHashMode = "recursive";
    outputHashAlgo = "sha256";
    outputHash =
      hashes.${stdenvNoCC.hostPlatform.system}
        or (throw "machien-stack has no node_modules hash for ${stdenvNoCC.hostPlatform.system}");
  };
in
stdenv.mkDerivation {
  pname = "machien-stack";
  version = (lib.importJSON ./package.json).version;
  inherit src;

  nativeBuildInputs = [ bun ] ++ lib.optional stdenv.hostPlatform.isLinux autoPatchelfHook;
  buildInputs = lib.optional stdenv.hostPlatform.isLinux stdenv.cc.cc.lib;

  configurePhase = ''
    runHook preConfigure
    mkdir -p "$TMPDIR/bun-node"
    ln -s ${lib.getExe bun} "$TMPDIR/bun-node/node"
    export PATH="$TMPDIR/bun-node:$PATH"
    cp -r ${node_modules} node_modules
    chmod -R u+w node_modules
    patchShebangs node_modules
    ${lib.optionalString stdenv.hostPlatform.isLinux "autoPatchelf node_modules"}
    runHook postConfigure
  '';

  buildPhase = ''
    runHook preBuild
    export HOME=$TMPDIR
    bun run build
    runHook postBuild
  '';

  installPhase = ''
    runHook preInstall
    cp -r dist $out
    runHook postInstall
  '';

  dontFixup = true;

  passthru = { inherit node_modules; };

  meta = {
    description = "Effect and Solid Worker project for celld";
    platforms = lib.attrNames hashes;
  };
}
