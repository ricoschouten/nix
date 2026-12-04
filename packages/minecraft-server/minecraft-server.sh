data=${XDG_DATA_HOME:-$HOME/.local/share}/minecraft-server
state=${XDG_STATE_HOME:-$HOME/.local/state}/minecraft-server
cache=${XDG_CACHE_HOME:-$HOME/.cache}/minecraft-server

place() {
  local target=$1/$2
  mkdir -p "$target"
  if [ -d "$data/$2" ] && [ ! -L "$data/$2" ]; then
    cp -a "$data/$2/." "$target/"
    rm -rf "${data:?}/$2"
  fi
  ln -sfn "$target" "$data/$2"
}

mkdir -p "$data"
for dir in logs crash-reports; do
  place "$state" "$dir"
done
for dir in libraries versions .fabric; do
  place "$cache" "$dir"
done

cd "$data"

echo "eula=true" > eula.txt

printf "Syncing pack... "
if java -jar @bootstrap@ \
  --bootstrap-main-jar @installer@ \
  --bootstrap-no-update --no-gui --side server \
  "file://@pack@/pack.toml" >"$state/packwiz-installer.log" 2>&1; then
  echo "done"
else
  echo "failed"
  cat "$state/packwiz-installer.log" >&2
  exit 1
fi

cp -R --no-preserve=mode "@pack@/server/." "$data/"

password=$data/rcon.password
if [ ! -s "$password" ]; then
  (umask 077 && head -c 48 /dev/urandom | base64 | tr -d "/+=\n" >"$password")
fi
sed -i \
  -e "s/^enable-rcon=.*/enable-rcon=true/" \
  -e "s/^rcon.password=.*/rcon.password=$(<"$password")/" \
  "$data/server.properties"

libraries="@libraries@"
if [ -n "$libraries" ]; then
  export LD_LIBRARY_PATH="$libraries${LD_LIBRARY_PATH:+:$LD_LIBRARY_PATH}"
fi

if [ "$#" -eq 0 ]; then
  set -- -Xms4G -Xmx4G
fi
exec > >(grep --line-buffered -v -E "^Starting net\.fabricmc\.|^[0-9:]{8} WARN +Send failed, errno=101$") 2>&1
exec @server@ \
  -Dlog4j.configurationFile=@log4j@ \
  --enable-native-access=ALL-UNNAMED \
  --sun-misc-unsafe-memory-access=allow \
  "$@"
