{
  writeShellApplication,
  nvd,
  git,
  tack,
}:
writeShellApplication {
  name = "nixos";
  runtimeInputs = [
    nvd
    git
    tack
  ];
  text = builtins.readFile ./nixos-cli.sh;
}
