#!/bin/sh
# The opening for two on two PCs (List 16): the host plays scenario l16_net, a second game is the guest, over localhost only.
#   tools/net_opening.sh [home|road|together]     a part, or all of it in one launch; nothing is drawn, real time on both
#   DRAW=1                      drawn, for pictures (guest: appdata/playtest_<place>/FindingNaresh/net/guest_*.png)
#   NETARGS="--netcut=state"    the link broken on purpose (l16_net): it must fail.   LAG=100  a fake round trip
cd "$(dirname "$0")/.."
export L16_PART="${1:-all}"
PORT=24667
[ -z "$DRAW" ] && H=--headless
G="$(pwd -W)/appdata/playtest_net_guest"
mkdir -p "$G"
GL="$(pwd)/appdata/net_guest_$L16_PART.log"
HL="$(pwd)/appdata/net_host_$L16_PART.log"
COMMON="--netopen --netport=$PORT --lag=${LAG:-0}"
TIMEOUT="${TIMEOUT:-300}"
( export MPG_DATA="$G"; exec timeout "$TIMEOUT" tools/run_game.sh $H --resolution 1600x900 --position 4000,0 -- --net=join $COMMON --world-cache ) > "$GL" 2>&1 &
GP=$!
( export MPG_DATA="$(pwd -W)/appdata/playtest_net_host"; mkdir -p "$MPG_DATA"; exec timeout "$TIMEOUT" tools/run_game.sh $H --resolution 1600x900 --position 4000,0 -- --playtest=l16_net --net=host $COMMON $NETARGS --world-cache --refocus=0 ) > "$HL" 2>&1
R=1; grep -q "==== 0 failure(s) ====" "$HL" && ! grep -q "SCRIPT ERROR" "$HL" && R=0
for i in 1 2 3 4 5 6; do kill -0 $GP 2>/dev/null || break; sleep 1; done
kill $GP 2>/dev/null
grep "TABLE\|mirror {\|\[mirror\]" "$HL" | cut -c1-900
echo "== guest"
grep "RESULT\|SCRIPT ERROR\|\[test desktop\]\|\[mirror\]" "$GL" | sort | uniq -c | sort -rn | head -14
grep -q "SCRIPT ERROR" "$GL" && R=1
exit $R
