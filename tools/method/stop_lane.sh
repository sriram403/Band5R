#!/usr/bin/env bash
# Stop ONE lane of this copy and verify it is gone (T4 v2 / T3 v2 lanes; adoption B3, 2026-12-03).
#   tools/method/stop_lane.sh [lane]          an EXTERNAL stop (you or a watcher aborting a run): the game is told to
#                                             end the walk (abort file: the owner keeps its evidence and prints its
#                                             WALK END line), then the lock owner's whole process tree and the game
#                                             are killed by exact pid; verified: every pid gone, no game, lock free
#   tools/method/stop_lane.sh [lane] --own    the lane's owner after its own walk (play_walk.sh / record_walk.sh):
#                                             the game only (quit, then kill what is left), verified
# The work: tools/method/lanestop.py (why: its header). Other lanes' games are never touched.
# Exit 0 = gone (verified), 4 = still there / not verified.
# Plant (env, test only): STOP_LANE_OLD=1 = the old stop (the game only, asked of the finder before and after):
# tools/method/stop_lane_check.sh check 1 must FAIL with it.
cd "$(dirname "$0")/../.."
own=""
lane=""
for a in "$@"; do
	case "$a" in
	--own) own="--own" ;;
	*) lane="$a" ;;
	esac
done
if [ "$STOP_LANE_OLD" != 1 ]; then
	python tools/method/lanestop.py stop "$lane" $own
	exit $?
fi
# --- STOP_LANE_OLD=1: the stop as it was before 2026-12-03 (plant) ---
LANE="$lane" python tools/live.py --quit --timeout 8 >/dev/null 2>&1
for i in $(seq 1 15); do
	p=$(python tools/method/godot_guard.py --pids "$lane")
	[ -z "$p" ] && break
	sleep 1
done
p=$(python tools/method/godot_guard.py --pids "$lane")
if [ -n "$p" ]; then
	for x in $p; do taskkill //PID "$x" //F >/dev/null 2>&1; done
	sleep 2
	p=$(python tools/method/godot_guard.py --pids "$lane")
fi
if [ -z "$p" ]; then
	echo "stop: lane '${lane:-a}' game gone (verified)"
	exit 0
fi
echo "stop: lane '${lane:-a}' game STILL RUNNING: $p"
exit 4
