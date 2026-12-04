{
  outputs =
    args:
    let
      inputs = import ./.tack { } // args;
    in
    inputs.flake-parts.lib.mkFlake { inherit inputs; } (inputs.import-tree ./modules);
}
