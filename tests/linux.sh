#!/bin/sh
set -eu
export XDG_DATA_HOME="$RUNNER_TEMP/welcome data"
export XDG_CONFIG_HOME="$RUNNER_TEMP/welcome config"
base="$XDG_DATA_HOME/codex-welcome"
sample="$RUNNER_TEMP/mock app"
mkdir -p "$sample/resources"
cp /bin/sleep "$sample/chatgpt"
cp /bin/sleep "$sample/codex"
sh install.sh
trap 'sh install.sh uninstall' EXIT
sh install.sh status | grep '^running'
desktop-file-validate "$XDG_CONFIG_HOME/autostart/codex-welcome.desktop"
# A CLI process without a desktop bundle must not trigger playback.
"$sample/codex" 2
if pgrep -u "$(id -u)" -x mpv; then exit 1; fi
touch "$sample/resources/app.asar"
"$sample/chatgpt" 12 &
pid=$!
sleep 2
pgrep -u "$(id -u)" -x mpv
sleep 6
if pgrep -u "$(id -u)" -x mpv; then exit 1; fi
wait "$pid"
sh install.sh preview --mute
sh install.sh uninstall
test ! -e "$XDG_CONFIG_HOME/autostart/codex-welcome.desktop"
test ! -e "$base"
trap - EXIT
