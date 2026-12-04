data=${XDG_DATA_HOME:-$HOME/.local/share}/minecraft-server
state=${XDG_STATE_HOME:-$HOME/.local/state}/minecraft-server

if [ "${TUIOS_ENV:-}" != 1 ]; then
  echo "minecraft-dashboard: run this inside a tuios pane" >&2
  exit 1
fi

rcon() {
  [ -s "$data/rcon.password" ] || return 1
  MCRCON_PASS=$(<"$data/rcon.password") timeout 5 mcrcon -c -H 127.0.0.1 \
    -P "$(sed -n 's/^rcon.port=//p' "$data/server.properties")" "$@" 2>/dev/null
}

server_pid() {
  pgrep -u "$(id -u)" -f -- '-jar [^ ]*fabric-server-launch[^ ]*/launch\.jar' | head -n 1
}

duration() {
  local s=$1
  if [ "$s" -ge 86400 ]; then
    echo "$((s / 86400))d $((s % 86400 / 3600))h"
  elif [ "$s" -ge 3600 ]; then
    echo "$((s / 3600))h $((s % 3600 / 60))m"
  else
    echo "$((s / 60))m $((s % 60))s"
  fi
}

events() {
  grep -E '/(WARN|ERROR)\] |\(net\.minecraft\.server\.MinecraftServer\): (System chat: .* (joined|left) the game|(\[Not Secure\] )?<)' \
    "$state/logs/latest.log" 2>/dev/null | tail -n 30 | jq -R -s -c '
      split("\n")
      | map(select(length > 0)
        | capture("^\\[(?<time>[0-9:]+)\\] \\[.*?/(?<level>[A-Z]+)\\] \\([^)]*\\): (?<text>.*)$")
        | .text |= sub("^System chat: "; "")
        | .kind = (if .level == "ERROR" then "error"
                   elif .level == "WARN" then "warning"
                   elif (.text | test(" joined the game$")) then "join"
                   elif (.text | test(" left the game$")) then "leave"
                   else "chat" end)
        | {time, kind, text})
      | reverse'
}

players='[]'
mspt_history='[]'

snapshot() {
  local pid answer list tick running=false status=stopped role=mute online=0 max=20 names=""
  local mspt=null rss=0 uptime="–"
  pid=$(server_pid || true)
  if [ -n "$pid" ]; then
    status=starting
    role=warning
    uptime=$(duration "$(ps -o etimes= -p "$pid" | tr -d ' ')")
    rss=$(sed -n 's/^VmRSS:[[:space:]]*\([0-9]*\) kB/\1/p' "/proc/$pid/status")
    if answer=$(rcon list "tick query"); then
      list=$(grep -m 1 "players online" <<<"$answer" || true)
      tick=$answer
      running=true
      status=running
      role=success
      online=$(sed -nE 's/^There are ([0-9]+) of a max of ([0-9]+) players online.*/\1/p' <<<"$list")
      max=$(sed -nE 's/^There are ([0-9]+) of a max of ([0-9]+) players online.*/\2/p' <<<"$list")
      names=$(sed -nE 's/^There are .* players online: ?//p' <<<"$list")
      mspt=$(grep -oE 'Average time per tick: [0-9.]+' <<<"$tick" | grep -oE '[0-9.]+$' || true)
      mspt=${mspt:-null}
    fi
  fi
  players=$(jq -c --argjson v "${online:-0}" '. + [$v] | .[-60:]' <<<"$players")
  mspt_history=$(jq -c --argjson v "$mspt" 'if $v == null then . else . + [$v] | .[-60:] end' <<<"$mspt_history")
  jq -n -c \
    --argjson running "$running" --arg status "$status" --arg role "$role" \
    --argjson online "${online:-0}" --argjson max "${max:-20}" --arg names "$names" \
    --argjson mspt "$mspt" --argjson rss "${rss:-0}" --arg uptime "$uptime" \
    --argjson players "$players" --argjson mspt_history "$mspt_history" \
    --argjson events "$(events)" '
      def r(p; v): {op: "replace", path: p, value: v};
      [
        r("/running"; $running),
        r("/status"; $status),
        r("/status_role"; $role),
        r("/online"; $online),
        r("/max"; $max),
        r("/players"; $names | split(", ") | map(select(length > 0)
          | {name: ., edition: (if startswith(".") then "Bedrock" else "Java" end)})),
        r("/mspt"; if $mspt == null then "–" else "\($mspt * 10 | round / 10) ms" end),
        r("/tps"; if $mspt == null then "–" else "\([20, 1000 / ([$mspt, 0.001] | max)] | min * 10 | round / 10)" end),
        r("/memory"; if $rss == 0 then "–" else "\($rss / 1048576 * 10 | round / 10) GiB" end),
        r("/uptime"; $uptime),
        r("/history"; {players: $players, mspt: (if $mspt_history == [] then [0] else $mspt_history end)}),
        r("/events"; $events)
      ]'
}

exec {surface_fd}< <(tuios tml show @dashboard@ --pane --name "minecraft dashboard" --events)
read -r -u "$surface_fd" opened
surface=$(jq -r .surface <<<"$opened")

(
  while ops=$(snapshot) && tuios tml patch "$surface" "$ops" >/dev/null 2>&1; do
    sleep 3
  done
) &
updater=$!
trap 'kill "$updater" 2>/dev/null || true; tuios tml close "$surface" >/dev/null 2>&1 || true' EXIT

echo "minecraft-dashboard: showing the dashboard in its own pane. Close that pane, or press Ctrl-C here, to stop."

while read -r -u "$surface_fd" event; do
  case $(jq -r '.tml.name // empty' <<<"$event") in
    command)
      command=$(jq -r '.tml.value // empty' <<<"$event")
      [ -n "$command" ] || continue
      if [[ $command =~ ^say[[:space:]]+(.+)$ ]]; then
        command="tellraw @a $(jq -n -c --arg m "${BASH_REMATCH[1]}" '"[Server] " + $m')"
      fi
      output=$(rcon "$command" || echo "The server did not answer.")
      tuios tml patch "$surface" "$(jq -n -c --arg o "> $command"$'\n'"$output" \
        '[{op: "replace", path: "/output", value: $o}, {op: "replace", path: "/confirm_stop", value: false}]')" >/dev/null 2>&1 || true
      ;;
    start)
      tuios new-window -s "$TUIOS_SESSION" minecraft-server --no-focus -- @start@ >/dev/null
      ;;
  esac
done
