#!/bin/sh
# Automated runs use a private Windows desktop. Use the logs and screenshots
# in FindingNaresh/_shots to watch progress.
#   tools/run_test.sh                  smoke, ~3 min: base gym controls + one short world check per system
#   tools/run_test.sh ghat,ghat_menu   just these scenarios (after a fix: the ones for the change)
#                                      in this order; split into several launches where needed
#   tools/run_test.sh set:puzzles      one area: set:opening / gyms / puzzles / creatures / driving / world
#   tools/run_test.sh full             everything (before a push or a hand-over)
#   tools/run_test.sh resume           carry on with the last run that broke off (a crash,
#                                      a timeout, a closed window, a PC restart): the scenarios
#                                      it finished are skipped, their results kept
#   python tools/gen/layout_check.py  road check (no game window)
#   GYM=base tools/run_test.sh         in a gym (test map) instead of the world
#   ARGS="--extent=4000" tools/run_test.sh perf   extra game arguments
#   NO_CHECK=1 tools/run_test.sh ...              skip the compile check first
#   TIMEOUT=5400 tools/run_test.sh full           seconds before one game process is
#                                                 killed as hung (default 3600)
#   FAST=1 tools/run_test.sh ghat_net             speed research T1 (pilot, 2026-11-10): every
#                                                 frame advances exactly 1/60 s (--fixed-fps 60),
#                                                 no vsync, no frame cap: the game runs as fast
#                                                 as the PC can. NOT qualified for any check yet.
#   QUICK=1 tools/run_test.sh l14_van             draws nothing, every tick is exactly 1/60 s, as fast as
#                                                 the PC can. Logic only: no pictures, no frame rate.
#   ENGINE_ARGS="--fixed-fps 60" tools/run_test.sh ...  engine arguments (before the --)
#   VERBOSE=1 tools/run_test.sh ...               the game's whole output on the screen too
# The plans are in tools/test_plan.sh (shared with the headless runner).
# The screen shows launches, FAILs, script errors, times and one summary; the
# game's whole output is in appdata/playtest/runs/seg_<n>.log.
# Exit code: 0 everything asked ran and passed, 1 a failure, 2 a wrong name or
# argument (no game started), 3 the game broke off, 4 INCOMPLETE (something
# asked never finished; `resume` runs what is missing).
# For tools/method/runner_check.py: GAME_CMD (in place of tools/run_game.sh) and
# LOAD_CMD (in place of the PC load probe).
DIR="$(dirname "$0")"
. "$DIR/test_plan.sh"
GAME_CMD="${GAME_CMD:-$DIR/run_game.sh}"
# Save/load scenarios must never overwrite a player's own slots. Godot still
# writes only inside MPG/appdata, in a separate play-test profile.
export MPG_DATA="$(cd "$DIR/.." && pwd -W 2>/dev/null || pwd)/appdata/playtest${LANE:+_$LANE}"
RUNS="$MPG_DATA/runs"
PROGRESS="$RUNS/progress.txt"
mkdir -p "$RUNS"
# one argument only: a second word was silently dropped (2026-11-10: "ramp_load save" ran 1 of 2)
if [ $# -gt 1 ]; then echo "run_test.sh takes ONE argument: join scenarios with commas (got: $*)"; exit 2; fi
# The run's identity: the plan and $GYM. `resume` reuses the last one's.
PLAN="$1"
if [ "$PLAN" = "resume" ]; then
	if [ ! -f "$RUNS/plan.txt" ] || { [ -f "$RUNS/finished.txt" ] && ! grep -q INCOMPLETE "$RUNS/finished.txt"; }; then
		echo "Nothing to resume: the last run finished (or there was none)."
		[ -f "$RUNS/summary.txt" ] && cat "$RUNS/summary.txt"
		exit 0
	fi
	PLAN=$(sed -n 1p "$RUNS/plan.txt")
	GYM=$(sed -n 2p "$RUNS/plan.txt")
	export GYM
	echo "Resuming '${PLAN:-smoke}'${GYM:+ in gym $GYM} (finished scenarios are skipped)"
	RESUMED=1
fi
SEGMENTS=$(test_plan "$PLAN")
wrong=$(echo "$SEGMENTS" | unknown_names | in_a_line)
if [ -n "$wrong" ] || [ -z "$SEGMENTS" ]; then
	echo "==== no such scenario: ${wrong:-(none asked)}: nothing run ===="
	exit 2
fi
rm -f "$RUNS/finished.txt" "$RUNS/summary.txt"
if [ -z "$RESUMED" ]; then
	rm -f "$PROGRESS" "$RUNS/load.txt" "$RUNS"/seg_*.log
	printf '%s\n%s\n' "$PLAN" "$GYM" > "$RUNS/plan.txt"
fi
: >> "$PROGRESS"
case "$PLAN" in
*,*) [ "$(echo "$SEGMENTS" | wc -l)" -gt 1 ] && echo "split into separate launches: $(echo "$SEGMENTS" | awk '{ sub(/^[^|]*\|/, ""); printf "%s%s", (NR > 1 ? " | " : ""), $0 }')" ;;
esac

# How busy the PC is, one line (kept in load.txt for the summary).
pc_load() {
	if [ -n "$LOAD_CMD" ]; then l=$($LOAD_CMD)
	else l=$(powershell.exe -NoProfile -NonInteractive -ExecutionPolicy Bypass -File "$DIR/method/pc_load.ps1" 2>/dev/null | tr -d '\r'); fi
	cpu=${l%%|*}
	other=${l#*|}
	case "$cpu" in
	""|*[!0-9]*) echo "PC load at the $1: could not be measured" ;;
	*)
		level=ok
		{ [ "$cpu" -ge 50 ] || [ -n "$other" ]; } && level=HIGH
		echo "PC load at the $1: CPU $cpu %, other games or heavy programs: ${other:-none} ($level)" ;;
	esac | tee -a "$RUNS/load.txt"
}

# What the screen shows of the game's output (each different error once).
screen() {
	if [ -n "$VERBOSE" ] || [ "$scen" = live ]; then cat; return; fi      # tools/live.py reads it all
	awk '
	/SCRIPT ERROR|Parse Error/ { at = !seen[$0]++; if (at) { print; fflush() }; next }
	at && /^ *at: / { print; fflush() }
	{ at = 0 }
	/^\[test\] PASS/ { next }
	/FAIL|^\[test\] time |failure\(s\) ====|^\[test desktop\]|INPUT GUARD/ { print; fflush() }'
}

missing() { echo "$SEGMENTS" | not_done "$PROGRESS" | in_a_line; }

pc_load start
# Compile first (~40 s): a script error would otherwise leave the game
# hanging on its failed load until TIMEOUT (10-60 minutes of nothing).
if [ -z "$NO_CHECK" ]; then
	check_log="$RUNS/compile.log"
	"$GAME_CMD" --headless --import > "$check_log" 2>&1
	if grep -q "SCRIPT ERROR" "$check_log"; then
		echo "==== the scripts don't compile: nothing run ===="
		grep -A2 "SCRIPT ERROR" "$check_log" | grep -v "depended scripts" | head -20
		exit 1
	fi
fi
# engine arguments go before the -- (Godot's own), game arguments after it
[ -n "$FAST" ] && ENGINE_ARGS="--fixed-fps 60 --disable-vsync --max-fps 0 $ENGINE_ARGS"
[ -n "$QUICK" ] && ENGINE_ARGS="--headless --fixed-fps 60 $ENGINE_ARGS"
[ -n "$ENGINE_ARGS" ] && echo "engine args: $ENGINE_ARGS"
# the worked-out ground and forest are reused between launches until a world,
# puzzle or core script changes; NO_CACHE=1 works them out afresh
WORLD_CACHE=--world-cache
[ -n "$NO_CACHE" ] && WORLD_CACHE=
n=0
while IFS= read -r line <&3; do
	n=$((n + 1))
	gym=${line%%|*}
	scen=${line#*|}
	seg_log="$RUNS/seg_$n.log"
	if grep -qxF "segment	$line" "$PROGRESS"; then
		echo "==== segment $n ($line): finished in the earlier run, skipped ===="
		continue
	fi
	echo "==== segment $n: ${gym:-world} | $scen ===="
	echo "==== launch $(date)" >> "$seg_log"
	# the whole output into the segment's log (Godot's own log is replaced each launch);
	# a resumed segment adds to what it logged before
	timeout "${TIMEOUT:-3600}" "$GAME_CMD" --resolution 1600x900 --position 4000,0 $ENGINE_ARGS -- "--playtest=$scen" ${gym:+"--gym=$gym"} $ARGS $WORLD_CACHE --refocus=0 "--progress=$PROGRESS" 2>&1 3<&- | tee -a "$seg_log" | screen
	[ "$scen" = live ] && { echo "live: ended (no scenarios, no verdict)"; exit 0; }
	# Finished only if it got to its summary line; otherwise it crashed or hung
	# (killed by the timeout): stop, so `resume` carries on from its last scenario.
	if ! awk '/^==== launch/ { f = 0 } /==== [0-9]+ failure\(s\) ====/ { f = 1 } END { exit !f }' "$seg_log"; then
		pc_load end
		echo "Segment $n ($line) broke off before its end (crash or timeout)."
		echo "INCOMPLETE, asked but not finished: $(missing)"
		echo "Run 'tools/run_test.sh resume' to carry on from the scenario it was in."
		exit 3
	fi
	[ -z "$(echo "$line" | not_done "$PROGRESS")" ] && printf 'segment\t%s\n' "$line" >> "$PROGRESS"
done 3<<EOT
$SEGMENTS
EOT
pc_load end
# One summary for the whole run, from the progress file and the segment logs
# (earlier, broken-off runs of it included).
fails=$(grep -c "^fail	" "$PROGRESS")
missed=$(missing)
# a script error aborts a scenario without a FAIL line: report it
problems=$(grep -l "SCRIPT ERROR" "$RUNS"/seg_*.log)
{
	echo "==== RUN '${PLAN:-smoke}'${GYM:+ (gym $GYM)}: $n segment(s), $(grep -c "^done	" "$PROGRESS") scenario(s), $fails failure(s) ===="
	busy=$(grep -c "(HIGH)$" "$RUNS/load.txt")
	awk -F'\t' -v busy="$busy" '$1 == "fail" {
		split($2, k, "|")
		again = (busy > 0 && tolower($4) ~ /fps|frame rate/) ? "  [RERUN ON A QUIET PC]" : ""
		printf "  - [%s] %s: %s%s\n", (k[1] == "" ? "world" : k[1]), $3, $4, again
	}' "$PROGRESS"
	[ -n "$problems" ] && echo "Problems:" && echo "$problems" | sed 's/^/  script errors, see /'
	[ -n "$missed" ] && echo "INCOMPLETE, asked but not finished: $missed"
} | tee "$RUNS/summary.txt"
echo "$(date)${missed:+ INCOMPLETE}" > "$RUNS/finished.txt"
[ -n "$missed" ] && exit 4
[ "$fails" = "0" ] && [ -z "$problems" ]
