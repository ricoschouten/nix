state=${XDG_STATE_HOME:-$HOME/.local/state}/minecraft-server

if [ "$#" -eq 0 ]; then
  set -- "$state/logs/latest.log"
fi
exec lnav -I @lnav@ "$@"
