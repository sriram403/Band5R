#!/bin/sh
# Online co-op test: join the frames of a CAPTURE=1 tools/net_test.sh <lag> run into one side-by-side video
# (Godot's Movie Maker, MJPEG .avi: plays in VLC / Windows Media Player) and a contact sheet (a tile every 4 s).
#   tools/net_video.sh 100                       -> appdata/videos/net_test_lag100.avi, net_test_lag100_sheet.png
#   NAME=net_test_lag200_predicted tools/net_video.sh 200   -> appdata/videos/net_test_lag200_predicted.avi, ..._sheet.png
cd "$(dirname "$0")/.."
LAG=${1:-0}
NAME=${NAME:-net_test_lag$LAG}
export MPG_DATA="$(pwd -W)/appdata/nettest"
OUT="$(pwd -W)/appdata/videos"
mkdir -p "$OUT"
# the render window must not take the keyboard (as tools/net_test.sh): hand it straight back
ready="$MPG_DATA/focus_guard_ready_$$"
rm -f "$ready"
powershell.exe -NoProfile -NonInteractive -ExecutionPolicy Bypass -WindowStyle Hidden \
	-File "tools/focus_guard.ps1" -Seconds 40 -Ready "$ready" > /dev/null 2>&1 &
i=0
while [ ! -f "$ready" ] && [ $i -lt 50 ]; do sleep 0.1; i=$((i + 1)); done
rm -f "$ready"
tools/run_game.sh --write-movie "$OUT/$NAME.avi" --fixed-fps 12 --resolution 1600x500 --position 0,40 \
	-s res://scripts/net/NetVideo.gd -- "$LAG" "$OUT/${NAME}_sheet.png" 2>&1 | grep "\[video\]\|ERROR"
ls -la "$OUT/$NAME.avi"
