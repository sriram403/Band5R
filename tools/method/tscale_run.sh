#!/bin/sh
# The test speed's proof (the user, 2026-12-01: A): the ts_ scenarios in the ghat gym at 1x (lane a) and at 2x
# (lane b, LANE=b) side by side, then tools/method/tscale_diff.py: every measure SAME, in game time.
#   tools/method/tscale_run.sh                         the clean game: every scenario must be SAME
#   tools/method/tscale_run.sh pc_clock ts_clocks      a plant: that scenario must be DIFFERENT (the others SAME)
#   K=3 tools/method/tscale_run.sh                     another speed against 1x
# Watch it (CLAUDE.md "never fire and forget"): the two lanes print to notes/tscale/<tag>_1x.out / _2x.out.
DIR="$(cd "$(dirname "$0")/.." && pwd)"
ROOT="$(cd "$DIR/.." && pwd)"
PLANT="$1"
EXPECT="$2"
K="${K:-2}"
SCEN="${SCEN:-ts_clocks,ts_parked,ts_holds,ts_spring,ts_round}"
TAG="${PLANT:-clean}"
FIX=""
[ -n "$PLANT" ] && FIX="--method-fixture=$PLANT"
OUT="$ROOT/notes/tscale"
mkdir -p "$OUT"
echo "$(date +%T) $TAG 1x vs ${K}x: $SCEN" >> "$OUT/meter.log"
NO_CHECK=1 FAST=1 GYM=ghat ARGS="--test-speed=1 $FIX" TIMEOUT=900 "$DIR/run_test.sh" "$SCEN" > "$OUT/${TAG}_1x.out" 2>&1 &
pa=$!
LANE=b NO_CHECK=1 FAST=1 GYM=ghat ARGS="--test-speed=$K $FIX" TIMEOUT=900 "$DIR/run_test.sh" "$SCEN" > "$OUT/${TAG}_2x.out" 2>&1 &
pb=$!
wait $pa; ea=$?
wait $pb; eb=$?
echo "$(date +%T) $TAG done (lane exits $ea / $eb)" >> "$OUT/meter.log"
# a lane's own exit is judged by tscale_diff from its log (summary line, script errors, failed checks)
if [ -n "$EXPECT" ]; then
	python "$DIR/method/tscale_diff.py" "$OUT/${TAG}_1x.out" "$OUT/${TAG}_2x.out" --scen "$SCEN" --k "$K" --expect-different "$EXPECT"
else
	python "$DIR/method/tscale_diff.py" "$OUT/${TAG}_1x.out" "$OUT/${TAG}_2x.out" --scen "$SCEN" --k "$K"
fi
