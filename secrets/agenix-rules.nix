let
  age = "age12cteanr4s59swygm444hy4phx32jys740c5vlm4rv4p3jgjvu9eqcq43q2";
  ssh = "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIKu89+9UTdBMNpebUPJYDT55hFZMDKfXiC+iEzzlQLIE";
in
{
  "claude-oauth-token.age".publicKeys = [
    age
    ssh
  ];
}
