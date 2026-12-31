#!/bin/sh
# The desktop check (the user, 2026-12-01: "tests take over my mouse and keyboard and pop in front"): two test games
# at once ( the ghat gym's shortest scenario) while tools/method/focus_watch.ps1 samples the foreground
# window every ~50 ms. PASS = no focus, overlap or new cursor limits.
#   tools/method/focus_check.sh              the clean game: must PASS
#   tools/method/focus_check.sh focus_grab   simulated grab, success if detected
#   tools/method/focus_check.sh late_test_input   success if both games refuse capture
# ~50 s. Watch it: notes/focus/<tag>_watch.log grows a line at every change.
DIR="$(cd "$(dirname "$0")/.." && pwd)"
ROOT="$(cd "$DIR/.." && pwd)"
PLANT="$1"
TAG="${PLANT:-clean}"
FIX=""
SIM=""
# Test the detector without deliberately stealing the user's input.
[ "$PLANT" = focus_grab ] && SIM="-SimulateGrab"
OUT="$ROOT/notes/focus"
mkdir -p "$OUT"
rm -f "$OUT/${TAG}_watch.log"
powershell.exe -NoProfile -ExecutionPolicy Bypass -File "$DIR/method/focus_watch.ps1" -Seconds 50 $SIM -Out "$OUT/${TAG}_watch.log" > /dev/null 2>&1 &
pw=$!
sleep 2
python "$DIR/t.py" --once --draw ${PLANT:+--plant=$PLANT} --limit=120 ghat/ts_clocks > "$OUT/${TAG}_a.out" 2>&1 &
pa=$!
python "$DIR/t.py" --once --draw ${PLANT:+--plant=$PLANT} --limit=120 ghat/ts_clocks:ROUND=b > "$OUT/${TAG}_b.out" 2>&1 &
pb=$!
wait $pa; ea=$?; wait $pb; eb=$?
wait $pw; ew=$?
tail -1 "$OUT/${TAG}_watch.log"
if [ "$PLANT" = late_test_input ]; then
    [ "$(grep -l 'INPUT GUARD: gym would capture' "$ROOT"/appdata/t/ghat_ts_clocks*.log | wc -l)" = 2 ] && [ "$ew" = 0 ]
    exit $?
fi
[ "$ea" = 0 ] && [ "$eb" = 0 ] || { echo "FOCUS_CHECK game failed"; exit 2; }
if [ "$PLANT" = focus_grab ]; then
    [ "$ew" = 1 ] && grep -q 'FOCUS_WATCH fg_game=1 ' "$OUT/${TAG}_watch.log"
    exit $?
fi
if [ "$ew" = 0 ]; then echo "FOCUS_CHECK clean PASS"; else echo "FOCUS_CHECK clean FAIL"; fi
exit "$ew"
