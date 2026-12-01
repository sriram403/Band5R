#!/bin/sh
# the five plants, each alone on its own scenario (1x lane a, 2x lane b); each must come out DIFFERENT
cd "$(dirname "$0")/../.."
for row in "pc_clock ts_clocks" "frame_push ts_parked" "hold_frames ts_holds" "walk_frames ts_spring" "stop_frames ts_round"; do
	set -- $row
	SCEN=$2 tools/method/tscale_run.sh $1 $2 > notes/tscale/proof_$1.txt 2>&1
	echo "PROOF $1 on $2: exit $? $(head -1 notes/tscale/proof_$1.txt)"
done
echo "PLANTS DONE"
