flake=/etc/nixos
host=${NIXOS_HOST:-$(uname -n)}

usage() {
  cat <<EOF2
Usage: nixos <command> [args]

  switch             Rebuild and switch to the new configuration
  test               Rebuild and activate without making it the boot default
  boot               Rebuild and make it the boot default without activating
  build              Build only, then show what would change
  diff               Same as build
  update [pin...]    Update tack pins (all, or the pins/groups named), then show what would change
  look [pin...]      Show upstream drift of tack pins without updating
  rollback           Switch back to the previous generation
  generations        List system generations
  clean [age]        Delete generations older than age (default 7d) and collect garbage
  search <term>      Search nixpkgs
  repl               Open a nix repl with this configuration loaded
  edit               Open $flake in \$EDITOR
  cd                 Print $flake (use: cd "\$(nixos cd)")
EOF2
}

build_and_diff() {
  local out
  out=$(nix build --no-link --print-out-paths "$flake#nixosConfigurations.$host.config.system.build.toplevel")
  nvd diff /run/current-system "$out"
}

cmd=${1:-help}
shift || true

case "$cmd" in
  switch | test | boot)
    sudo nixos-rebuild "$cmd" --flake "$flake#$host" "$@"
    ;;
  build | diff)
    build_and_diff
    ;;
  update)
    (cd "$flake" && tack update "$@")
    build_and_diff
    ;;
  look)
    (cd "$flake" && tack look "$@")
    ;;
  rollback)
    sudo nixos-rebuild switch --rollback
    ;;
  generations | gens)
    nixos-rebuild list-generations
    ;;
  clean)
    sudo nix-collect-garbage --delete-older-than "${1:-7d}"
    ;;
  search)
    nix search nixpkgs "$@"
    ;;
  repl)
    nixos-rebuild repl --flake "$flake#$host"
    ;;
  edit)
    cd "$flake" && "${EDITOR:-nvim}" .
    ;;
  cd)
    echo "$flake"
    ;;
  help | -h | --help)
    usage
    ;;
  *)
    echo "nixos: unknown command '$cmd'" >&2
    usage >&2
    exit 1
    ;;
esac
