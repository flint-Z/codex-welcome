#!/usr/bin/env python3
"""Codex Welcome for Linux desktop sessions. No shell wrapping or .desktop overrides."""
import fcntl
import os
import shutil
import subprocess
import sys
import time
from pathlib import Path

HOME = Path.home()
BASE = Path(os.environ.get("XDG_DATA_HOME") or HOME/".local/share")/"codex-welcome"
ENTRY = Path(os.environ.get("XDG_CONFIG_HOME") or HOME/".config")/"autostart/codex-welcome.desktop"
SOURCE = Path(__file__).resolve()
MEDIA = SOURCE.parent.parent/"plugins/first-cursor/skills/first-cursor/hello/Intro.mp4"
MOVIE = BASE/"Intro.mp4"
OWNER = "flint-Z/codex-welcome/v7"
NAMES = {"codex", "chatgpt", "codex-desktop", "chatgpt-desktop"}
START = "X-CodexWelcome-Owner="+OWNER

def roots(proc=Path("/proc")):
    # Only inspect executable paths for same-user names. Ignore CLI, helpers and subprocesses.
    matches = {}
    for p in proc.iterdir():
        if not p.name.isdigit():
            continue
        try:
            if p.stat().st_uid != os.getuid() or (p/"comm").read_text().strip().lower() not in NAMES:
                continue
            exe = Path(os.readlink(p/"exe"))
            if exe.name.lower() not in NAMES:
                continue
            if not any((exe.parent/item).exists() for item in ("resources/app.asar","resources/app/package.json")):
                continue
            fields = (p/"stat").read_text().rsplit(")",1)[1].split()
            if fields[0] != "Z":
                matches[p.name] = (fields[1],fields[19])
        except (OSError,ValueError,IndexError,UnicodeError):
            continue
    return {(pid,start) for pid,(parent,start) in matches.items() if parent not in matches}

def player(movie, mute=False):
    args = ["mpv","--no-config","--load-scripts=no","--no-terminal","--fullscreen","--ontop",
            "--no-border","--no-osc","--osd-level=0","--cursor-autohide=always",
            "--input-conf="+str(BASE/"input.conf"),"--keep-open=no","--loop-file=no",
            "--audio-fallback-to-null=yes","--gpu-sw=yes","--volume=70","--title=Codex Welcome"]
    if mute:
        args.append("--mute=yes")
    if sys.argv[1:2] == ["preview"]:
        args.remove("--no-terminal")
        args.append("--msg-level=all=info,statusline=no")
    return subprocess.Popen(args+["--",str(movie)],stdin=subprocess.DEVNULL)

def busy():
    if not (BASE/"run.lock").exists():
        return False
    with (BASE/"run.lock").open("a") as f:
        try:
            fcntl.flock(f,fcntl.LOCK_EX|fcntl.LOCK_NB)
        except BlockingIOError:
            return True
    return False

def watch():
    with (BASE/"run.lock").open("a") as f:
        try:
            fcntl.flock(f,fcntl.LOCK_EX|fcntl.LOCK_NB)
        except BlockingIOError:
            return
        previous=roots()
        last=-100
        child=None
        while (BASE/"enabled").exists():
            time.sleep(.45)
            active=roots()
            now=time.monotonic()
            if active-previous and now-last>6 and (child is None or child.poll() is not None):
                child=player(MOVIE)
                last=now
            if child is not None and child.poll() is not None:
                child=None
            previous=active

def quote(s):
    # desktop entry parser first, Exec parser second
    if "\n" in s or "\r" in s:
        raise ValueError("Invalid path")
    s=s.replace("%","%%")
    return '"'+''.join(("\\" if c in '"\\$' or ord(c)==96 else "")+c for c in s).replace("\\","\\\\")+'"'

def install(cmd):
    if os.getuid()==0:
        raise SystemExit("Install as the desktop user without sudo.")
    if BASE.exists() and (not (BASE/"owner").is_file() or (BASE/"owner").read_text()!=OWNER):
        raise SystemExit("Refusing to replace an unrelated directory: "+str(BASE))
    if ENTRY.exists() and START not in ENTRY.read_text().splitlines():
        raise SystemExit("Autostart name already in use: "+str(ENTRY))
    if cmd=="status":
        print("running" if busy() else "stopped")
        return
    if cmd=="install":
        if not shutil.which("mpv"):
            raise SystemExit("Install mpv first and retry.")
        if not MEDIA.is_file():
            raise SystemExit("Missing Intro.mp4")
    (BASE/"enabled").unlink(missing_ok=True)
    for _ in range(35):
        if not busy():
            break
        time.sleep(.1)
    if busy():
        raise SystemExit("Still stopping. Retry in a moment.")
    if cmd=="uninstall":
        ENTRY.unlink(missing_ok=True)
        for name in ("linux.py","input.conf","Intro.mp4","run.lock","owner"):
            (BASE/name).unlink(missing_ok=True)
        if BASE.exists() and not any(BASE.iterdir()):
            BASE.rmdir()
        print("Removed Codex Welcome.")
        return
    BASE.mkdir(parents=True,exist_ok=True)
    (BASE/"owner").write_text(OWNER)
    shutil.copyfile(SOURCE,BASE/"linux.py")
    shutil.copyfile(MEDIA,MOVIE)
    (BASE/"input.conf").write_text("SPACE quit\nESC quit\nMBTN_LEFT quit\nm cycle mute\nM cycle mute\n")
    args=[sys.executable,"-B",str(BASE/"linux.py"),"watch"]
    ENTRY.parent.mkdir(parents=True,exist_ok=True)
    ENTRY.write_text("[Desktop Entry]\nType=Application\nName=Codex Welcome\nComment=Play the welcome animation on desktop app launch\nExec="+
                     " ".join(map(quote,args))+"\nTerminal=false\n"+START+"\n")
    (BASE/"enabled").touch()
    subprocess.Popen(args,stdin=subprocess.DEVNULL,stdout=subprocess.DEVNULL,stderr=subprocess.DEVNULL,start_new_session=True)
    for _ in range(35):
        if busy():
            print("Codex Welcome is running. Use the original desktop icon.")
            return
        time.sleep(.1)
    raise SystemExit("Could not start Codex Welcome.")

if __name__=="__main__":
    command=sys.argv[1] if len(sys.argv)>1 else "status"
    if command=="watch":
        watch()
    elif command=="preview":
        if not MOVIE.exists():
            raise SystemExit("Run sh install.sh first.")
        raise SystemExit(player(MOVIE,"--mute" in sys.argv).wait())
    elif command in {"install","uninstall","status"}:
        install(command)
    else:
        raise SystemExit("Use install, preview, status or uninstall.")
