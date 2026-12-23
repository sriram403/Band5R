#!/usr/bin/env bash
# A trial play of a planned walk, no recording (the dry runs before a take).
#   tools/play_walk.sh ghat               resume from the step the last run failed at (DEFAULT)
#   tools/play_walk.sh ghat --fresh       from step 1
#   tools/play_walk.sh ghat --from "<step name>"   (FROM_POINT=<run>/<i> names the point)
# A fresh game every time (a game-code fix needs one). T4 v2 (speed research, 2026-11-11): a resume
# goes through the gate (tools/live.py + tools/method/walkgate.py): the point is refused BEFORE any
# input if its identity changed or a boundary rule says so (then play --fresh: the real prefix);
# after the restore the game waits for the layer 1+2 verdict; layer 3 (+3 game s) DIFFERENT stops it.
# LANE=b: a second game of this copy (appdata/playtest_b, _shots_b, appdata/live_run_b.log).
# The walk file is checked first, without a game (tools/method/walk_lint.py: every fault at once), then the game tries its
# expressions before step 1 (LiveControl.gd's dry check). The screen shows the short version; the whole text is
# <run folder>/client.log.
# Prints the walk's lines as they come; exit 0 = DONE, 1 = FAILED, 3 = guard refused, 5 = gate refused,
# 7 = the walk itself refused (the walk file, or the dry check).
# The LAST line is always one of (adoption B3, 2026-12-03: a watcher reading end lines waited 3 min on a "lane busy"):
#   WALK END: DONE | WALK END: FAILED <why> | WALK END: REFUSED <why> | WALK END: NOT STARTED <why>
# Stop a running walk from outside with tools/method/stop_lane.sh (it ends the walk, then this wrapper's tree).
# Watch it while it runs (CLAUDE.md): read appdata/playtest[_<lane>]/FindingNaresh/live/walk.log.
# autoq (2026-11-17): a FAILED walk then qualifies a resume point by itself (tools/method/autoq.py: the nearest
# resumable point at or before the failed step, 2 resumes in new games that must end the same way); the default
# rerun resumes it (a REPAIR after a fix to the walk), or starts fresh with the reason printed. AUTOQ=0: skip.
cd "$(dirname "$0")/.."
# the fixed last line (plant END_LINE_OFF=1, test only: no end line; tools/method/stop_lane_check.sh check 2 FAILS)
END=""
walk_end() {
	local rc=$?
	if [ -n "$LANE_TOKEN" ] && [ "$AUTOQ_CHILD" != 1 ]; then python tools/method/lanelock.py release "$LANE_TOKEN"; fi
	[ "$END_LINE_OFF" = 1 ] && return
	if [ -z "$END" ]; then
		case "$rc" in 0) END="DONE" ;; *) END="FAILED exit $rc" ;; esac
	fi
	echo "WALK END: $END"
}
trap walk_end EXIT
# idea test 2: when this retry / run was invoked (unix s): the game logs each step's first action against it
export WALK_T0=${WALK_T0:-$(date +%s.%N)}
w=${1:?which walk, e.g. ghat}
shift
sfx=${LANE:+_$LANE}
export LANE WALK_PROFILE=${WALK_PROFILE:-play}
# the lane lock (GPT re-check B2): an ordinary walk OWNS the lane for its whole run (no other walk or qualification can
# write this lane's records meanwhile); a qualification / probe child runs under its parent's token (LANE_TOKEN)
if [ "$AUTOQ_CHILD" = 1 ]; then
	python tools/method/lanelock.py verify "$LANE_TOKEN" || { echo "child run without its parent's lane ownership: refused"; END="REFUSED no lane ownership (child)"; exit 3; }
else
	wpid=$(cat /proc/$$/winpid 2>/dev/null || echo $$)
	LANE_TOKEN=$(python tools/method/lanelock.py acquire play_walk "$wpid" "$w") || { END="REFUSED lane busy"; LANE_TOKEN=""; exit 3; }
	export LANE_TOKEN
fi
# NO_MAKE=1: play tools/live/<w>.json as it is (a hand-edited or planted variant)
[ -n "$NO_MAKE" ] || python "tools/live/make_$w.py" >/dev/null || { END="NOT STARTED make_$w.py failed"; exit 1; }
python tools/method/walk_lint.py "tools/live/$w.json" || { END="NOT STARTED the walk file has problems (listed above)"; exit 7; }
g=$(python tools/method/godot_guard.py "$LANE") || { echo "$g"; END="REFUSED guard: ${g#REFUSED: }"; END="${END:0:160}"; exit 3; }
echo "$g"
# T4 v2: the gate's identity / refusal check BEFORE a game is started (a refused point costs no launch)
gc=$(python tools/live.py --gate-check --walk "tools/live/$w.json" "$@") || { echo "$gc"; END="REFUSED gate (the point or the walk; lines above)"; exit 5; }
export MPG_DATA="$(pwd -W)/appdata/playtest$sfx"
live="appdata/playtest$sfx/FindingNaresh/live"
mkdir -p "$live"
rm -f "$live/log_seen" "$live/walk.log" "$live/instance.json" "$live/res.json" "$live/cmd.json" "$live/abort"
runlog="appdata/live_run$sfx.log"
# v8: PLANT=<name[,name]> starts the game with those planted bugs (tools/method/prove_v8.py; never a real walk)
legacy=""
case "$w" in f3|f3_fuel|f3_to_recall|v8probe|v8probe_scope|v8farnaresh) legacy=--legacy-decoy ;; esac
nohup tools/run_game.sh --resolution 1600x900 --position 4000,0 \
	-- --playtest=live $legacy --refocus=0 --lane=$LANE --shots-dir=res://_shots$sfx ${PLANT:+--method-fixture=$PLANT} > "$runlog" 2>&1 &
for i in $(seq 1 90); do
	grep -q "\[live\] ready" "$runlog" 2>/dev/null && break
	grep -m3 "Parse Error\|SCRIPT ERROR" "$runlog" 2>/dev/null && { echo "the game failed to start"; break; }
	sleep 2
done
grep -q "\[live\] ready" "$runlog" || { echo "the game didn't start"; tools/method/stop_lane.sh "$LANE" --own; END="NOT STARTED the game didn't start (script error or no ready line in 180 s)"; exit 1; }
out="appdata/tmp/play_walk$sfx.$$.out"
mkdir -p appdata/tmp
python tools/live.py --walk "tools/live/$w.json" "$@" | tee "$out" | sed -uE -f tools/method/walk_screen.sed
rc=${PIPESTATUS[0]}
tools/method/stop_lane.sh "$LANE" --own
# autoq (2026-11-17): a FAILED walk qualifies its resume point by itself (new games, child mode); never inside a
# qualification / probe child (AUTOQ_CHILD=1). Only with AUTOQ=1 since 2026-12-23: it started extra games by itself
# (the user may be playing) and its last try here saved nothing
run=$(grep -m1 "^RUN " "$out" | awk '{print $2}')
# adoption B4: the game has exited; keep its whole log + the failed step's lines in the run folder
if [ -n "$run" ]; then
	python tools/method/evidence.py "$live/points/$run" "$runlog" >> "$out"
	tail -1 "$out" | grep -E "MISSING|ERROR|nothing kept"
fi
res=$(grep -m1 "^RESULT: " "$out")
refl=$(grep -m1 "^REFUSED" "$out")
if [ -n "$run" ] && mv "$out" "$live/points/$run/client.log"; then echo "whole text: $live/points/$run/client.log"; else rm -f "$out"; fi
case "$rc" in
0) END="DONE" ;;
1) END="FAILED ${res#RESULT: FAILED at }"; END="${END:0:200}" ;;
5|6|7) refl=${refl#REFUSED }; END="REFUSED ${refl:-client exit $rc}"; END="${END:0:200}" ;;
*) END="FAILED client exit $rc${res:+: ${res:0:160}}" ;;
esac
if [ "$rc" = 1 ] && [ "$AUTOQ_CHILD" != 1 ] && [ "$AUTOQ" = 1 ] && [ -n "$run" ]; then
	python tools/method/autoq.py "$w" --run "$run"
fi
exit $rc
