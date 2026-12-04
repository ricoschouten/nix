data=${XDG_DATA_HOME:-$HOME/.local/share}/minecraft-server

if [ ! -s "$data/rcon.password" ]; then
  echo "minecraft-rcon: no RCON password yet; start the server once with minecraft-server" >&2
  exit 1
fi

MCRCON_PASS=$(<"$data/rcon.password")
export MCRCON_PASS
exec mcrcon -H 127.0.0.1 -P "$(sed -n 's/^rcon.port=//p' "$data/server.properties")" "$@"
