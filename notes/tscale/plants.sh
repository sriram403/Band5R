#!/bin/sh
# the five plants, each alone on its own scenario (1x lane a, 2x lane b); each must come out DIFFERENT.
# Exit 0 only when every plant was caught (GPT review #3: failures propagate).
cd "$(dirname "$0")/../.."
fails=0
for row in "pc_clock ts_clocks" "frame_push ts_parked" "hold_frames ts_holds" "walk_frames ts_spring" "stop_frames ts_round"; do
	set -- $row
	SCEN=$2 tools/method/tscale_run.sh $1 $2 > notes/tscale/proof_$1.txt 2>&1
	e=$?
	[ $e -ne 0 ] && fails=$((fails + 1))
	echo "PROOF $1 on $2: $( [ $e -eq 0 ] && echo CAUGHT || echo "NOT PROVED (exit $e)") $(grep -m1 "^ts_" notes/tscale/proof_$1.txt)"
done
echo "PLANTS DONE: $((5 - fails)) / 5 caught"
[ $fails -eq 0 ]
