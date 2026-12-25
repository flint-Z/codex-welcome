#!/bin/sh
set -eu
export XDG_DATA_HOME="$RUNNER_TEMP/welcome data"
export XDG_CONFIG_HOME="$RUNNER_TEMP/welcome config"
base="$XDG_DATA_HOME/codex-welcome"
sample="$RUNNER_TEMP/mock app"
mkdir -p "$sample/resources"
# Build a standalone process. Some distros dispatch /bin/sleep via argv[0].
cc -x c -o "$sample/chatgpt" - <<'EOF'
#include <unistd.h>
#include <stdlib.h>
int main(int argc, char **argv) { return argc == 2 ? sleep(atoi(argv[1])) : 1; }
EOF
cp "$sample/chatgpt" "$sample/codex"
sh install.sh
trap 'sh install.sh uninstall' EXIT
sh install.sh status | grep '^running'
desktop-file-validate "$XDG_CONFIG_HOME/autostart/codex-welcome.desktop"
# A CLI process without a desktop bundle must not trigger playback.
"$sample/codex" 2
if pgrep -u "$(id -u)" -x mpv; then exit 1; fi
touch "$sample/resources/app.asar"
"$sample/chatgpt" 40 &
pid=$!
sleep 2
movie=$(pgrep -u "$(id -u)" -x mpv)
echo "Playback started: $movie"
# Allow for Xvfb software rendering and sound-server initialization.
for i in $(seq 1 20); do
    if ! kill -0 "$movie" 2>/dev/null; then break; fi
    sleep 1
done
sleep 1
if pgrep -u "$(id -u)" -x mpv; then exit 1; fi
kill "$pid"
wait "$pid" || true
start=$(date +%s)
sh install.sh preview --mute
elapsed=$(($(date +%s) - start))
test "$elapsed" -ge 5
test "$elapsed" -le 15
sh install.sh uninstall
test ! -e "$XDG_CONFIG_HOME/autostart/codex-welcome.desktop"
test ! -e "$base"
trap - EXIT
