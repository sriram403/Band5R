#!/bin/sh
# The desktop check (the user, 2026-12-01: "tests take over my mouse and keyboard and pop in front"): two test games
# at once (lanes a and b, the ghat gym's shortest scenario) while tools/method/focus_watch.ps1 samples the foreground
# window every ~50 ms. PASS = a game never held the keyboard longer than 0.25 s and never sat above the user's window.
#   tools/method/focus_check.sh              the clean game: must PASS
#   tools/method/focus_check.sh focus_grab   the planted bug: must FAIL (the launch grab)
# ~50 s. Watch it: notes/focus/<tag>_watch.log grows a line at every change.
DIR="$(cd "$(dirname "$0")/.." && pwd)"
ROOT="$(cd "$DIR/.." && pwd)"
PLANT="$1"
TAG="${PLANT:-clean}"
FIX=""
[ -n "$PLANT" ] && FIX="--method-fixture=$PLANT"
OUT="$ROOT/notes/focus"
mkdir -p "$OUT"
rm -f "$OUT/${TAG}_watch.log"
powershell.exe -NoProfile -ExecutionPolicy Bypass -File "$DIR/method/focus_watch.ps1" -Seconds 50 -Out "$OUT/${TAG}_watch.log" > /dev/null 2>&1 &
pw=$!
sleep 2
FAST=1 NO_CHECK=1 GYM=ghat ARGS="$FIX" TIMEOUT=120 "$DIR/run_test.sh" ts_clocks > "$OUT/${TAG}_a.out" 2>&1 &
pa=$!
LANE=b FAST=1 NO_CHECK=1 GYM=ghat ARGS="$FIX" TIMEOUT=120 "$DIR/run_test.sh" ts_clocks > "$OUT/${TAG}_b.out" 2>&1 &
pb=$!
wait $pa; wait $pb
wait $pw; ew=$?
tail -1 "$OUT/${TAG}_watch.log"
if [ $ew -eq 0 ]; then echo "FOCUS_CHECK $TAG PASS: keyboard back within 0.25 s, nothing in front"; else echo "FOCUS_CHECK $TAG FAIL: a test game took the keyboard or popped in front"; fi
[ -z "$PLANT" ] && exit $ew
[ $ew -ne 0 ] && exit 0 || exit 1
