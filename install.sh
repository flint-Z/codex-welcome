#!/bin/sh
set -eu
root=$(CDPATH='' cd -P "$(dirname "$0")" && pwd)
action=${1:-install}
case "$action" in
  install|uninstall|status|preview) ;;
  *) echo 'Usage: sh install.sh [install|uninstall|status|preview] [--mute]' >&2; exit 2 ;;
esac
case "$(uname -s)" in
  Linux)
    command -v python3 >/dev/null || { echo 'Install Python 3 and mpv first.' >&2; exit 1; }
    exec python3 -B "$root/platform/linux.py" "$action" "${2:-}"
    ;;
  Darwin) ;;
  *) echo 'Supported on macOS and Linux. Use Install.cmd on Windows.' >&2; exit 2 ;;
esac

if [ "$(id -u)" = 0 ]; then echo "Run as your desktop user, without sudo." >&2; exit 1; fi
base="$HOME/Library/Application Support/CodexWelcome"
label=com.flintz.codex-welcome
plist="$HOME/Library/LaunchAgents/$label.plist"
domain=gui/$(id -u)
bin="$base/CodexWelcome"
owner=flint-Z/codex-welcome/v7
if [ -e "$base" ] && [ "$(cat "$base/owner" 2>/dev/null || true)" != "$owner" ]; then
    echo "Unrelated existing directory: $base" >&2; exit 1
fi
if [ -f "$plist" ] && [ "$(plutil -extract ProgramArguments.0 raw "$plist")" != "$bin" ]; then
    echo 'Existing LaunchAgent has another target.' >&2; exit 1
fi
if [ "$action" = status ]; then
    if launchctl print "$domain/$label" >/dev/null 2>&1; then echo running; else echo stopped; fi
    exit
fi
if [ "$action" = preview ]; then
    [ -x "$bin" ] || { echo 'Run sh install.sh first.' >&2; exit 1; }
    exec "$bin" --preview "${2:-}"
fi
if [ "$action" = install ]; then
    xcrun --find swiftc >/dev/null || { echo 'Install Xcode Command Line Tools with xcode-select --install.' >&2; exit 1; }
    test -r "$root/plugins/first-cursor/skills/first-cursor/hello/Intro.mp4"
    temp=$(mktemp -d)
    trap 'rm -f "$temp/CodexWelcome"; rmdir "$temp"' EXIT
    xcrun swiftc -swift-version 5 -O "$root/platform/Mac.swift" -o "$temp/CodexWelcome"
fi
if [ -f "$plist" ] && launchctl print "$domain/$label" >/dev/null 2>&1; then
    launchctl bootout "$domain/$label"
fi
if [ "$action" = uninstall ]; then
    rm -f "$plist" "$base/Intro.mp4" "$bin" "$base/owner" "$base/mute"
    rmdir "$base" 2>/dev/null || true
    echo 'Removed Codex Welcome.'
    exit
fi
mkdir -p "$base" "$HOME/Library/LaunchAgents"
printf '%s\n' "$owner" > "$base/owner"
install -m 755 "$temp/CodexWelcome" "$bin"
cp "$root/plugins/first-cursor/skills/first-cursor/hello/Intro.mp4" "$base/Intro.mp4"
"$bin" --check
plutil -create xml1 "$plist"
plutil -insert Label -string "$label" "$plist"
plutil -insert ProgramArguments -array "$plist"
plutil -insert ProgramArguments.0 -string "$bin" "$plist"
plutil -insert RunAtLoad -bool true "$plist"
plutil -lint "$plist"
launchctl bootstrap "$domain" "$plist"
echo 'Codex Welcome is enabled for your login. Use the original app icon.'
