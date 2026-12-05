#!/bin/sh
# Online co-op test: join the frames of a CAPTURE=1 tools/net_test.sh <lag> run into one side-by-side video
# (Godot's Movie Maker, MJPEG .avi: plays in VLC / Windows Media Player) and a contact sheet (a tile every 4 s).
#   tools/net_video.sh 100   -> appdata/videos/net_test_lag100.avi, net_test_lag100_sheet.png
cd "$(dirname "$0")/.."
LAG=${1:-0}
export MPG_DATA="$(pwd -W)/appdata/nettest"
OUT="$(pwd -W)/appdata/videos"
mkdir -p "$OUT"
tools/run_game.sh --write-movie "$OUT/net_test_lag$LAG.avi" --fixed-fps 12 --resolution 1600x500 --position 0,40 \
	-s res://scripts/net/NetVideo.gd -- "$LAG" "$OUT/net_test_lag${LAG}_sheet.png" 2>&1 | grep "\[video\]\|ERROR"
ls -la "$OUT/net_test_lag$LAG.avi"
