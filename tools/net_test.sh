#!/bin/sh
# Online co-op test (branch pc/2026-12-05-online-coop-test): two game windows on this PC, connected over localhost,
# playing a fixed script (scripts/net/NetScript.gd): walk, a lap in the van, P2 drives, the shutter.
#   tools/net_test.sh 100            fake round trip 100 ms (0 = none)
#   CAPTURE=1 tools/net_test.sh 100  also save both windows as frames (for the video: tools/net_video.sh)
#   NETARGS="--netuntil=board" ...   extra game arguments to both (short runs while building: --netuntil=<phase>,
#                                    --netlap=<s>; the van mode: --vanmode=predict|extrap|interp)
#   Both automated games run on private desktops.
# Logs: appdata/nettest/host_<lag>.log, join_<lag>.log; the games' CSVs in appdata/nettest/FindingNaresh/net/.
# To play it yourself instead (no script): two shells,
#   tools/run_game.sh -- --net=host           and           tools/run_game.sh -- --net=join[=<host ip>]
cd "$(dirname "$0")/.."
LAG=${1:-0}
export MPG_DATA="$(pwd -W)/appdata/nettest"
mkdir -p "$MPG_DATA"
EXTRA=""
[ -n "$CAPTURE" ] && EXTRA="--netcapture"
HL="$MPG_DATA/host_$LAG.log"
JL="$MPG_DATA/join_$LAG.log"
tools/run_game.sh --resolution 800x450 --position 0,40 -- --net=host --nettest --lag=$LAG $EXTRA $NETARGS > "$HL" 2>&1 &
HP=$!
sleep 3
tools/run_game.sh --resolution 800x450 --position 806,40 -- --net=join --nettest --lag=$LAG $EXTRA $NETARGS > "$JL" 2>&1 &
JP=$!
echo "host pid $HP, joiner pid $JP (logs $HL, $JL)"
wait $HP $JP
grep -h "RESULT\|SCRIPT ERROR" "$HL" "$JL"
