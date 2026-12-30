#!/bin/sh
# The opening for two on two PCs (List 16): the host plays scenario l16_net, a second game is the guest, over localhost only.
#   tools/net_opening.sh [home|road|together]     a part, or all of it in one launch; nothing is drawn, real time on both
#   DRAW=1                      drawn, for pictures (guest: appdata/playtest_<place>/FindingNaresh/net/guest_*.png)
#   NETARGS="--netcut=state"    the link broken on purpose (l16_net): it must fail.   LAG=100  a fake round trip
# Two games = two places in the queue (SLOTS: the folder with slot.sh and slotq.sh).
cd "$(dirname "$0")/.."
SLOTS="${SLOTS:-$(git worktree list | head -1 | cut -d' ' -f1)/appdata/slots}"
if [ -z "$GUEST" ]; then
	export L16_PART="${1:-all}"
	Q=slot.sh          # both in the shorter queue of the drawn ones, also when nothing is drawn
	exec sh "$SLOTS/slot.sh" sh -c 'GUEST="${LANE:-a}"; export GUEST; exec sh "$0" sh tools/net_opening.sh' "$SLOTS/$Q"
fi
unset QUICK
PORT=$((24570 + $(printf %d "'$GUEST") ))
[ -z "$DRAW" ] && H=--headless
G="$(pwd -W)/appdata/playtest_net_$GUEST"
mkdir -p "$G"
GL="$(pwd)/appdata/net_guest_$L16_PART.log"
COMMON="--netopen --netport=$PORT --lag=${LAG:-0}"
export TIMEOUT="${TIMEOUT:-300}"
( export MPG_DATA="$G"; exec timeout "$TIMEOUT" tools/run_game.sh $H --resolution 1600x900 --position 4000,0 -- --net=join $COMMON --world-cache ) > "$GL" 2>&1 &
GP=$!
NO_CHECK=1 ENGINE_ARGS="$H" ARGS="--net=host $COMMON $NETARGS $ARGS" tools/run_test.sh l16_net | tee "$(pwd)/appdata/net_host_$L16_PART.log"
grep -q "^\[test\] FAIL\|INCOMPLETE\|SCRIPT ERROR\|broke off" "appdata/net_host_$L16_PART.log"; R=$((1 - $?))
for i in 1 2 3 4 5 6; do kill -0 $GP 2>/dev/null || break; sleep 1; done
kill $GP 2>/dev/null
grep "TABLE\|mirror {\|\[mirror\]" "$(pwd)/appdata/playtest${LANE:+_$LANE}/runs/seg_1.log" | cut -c1-900
echo "== guest"
grep "RESULT\|SCRIPT ERROR\|\[test desktop\]\|\[mirror\]" "$GL" | sort | uniq -c | sort -rn | head -14
grep -q "SCRIPT ERROR" "$GL" && R=1
exit $R
