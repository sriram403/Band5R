#!/usr/bin/env bash
# Adoption B3 (2026-12-03): the stop script + WALK END line checks (details: tools/method/stop_lane_check.py).
#   tools/method/stop_lane_check.sh 1|2|3|4|5|6     (plants: STOP_LANE_OLD=1 -> 1, 5 FAIL; END_LINE_OFF=1 -> 2 FAILS;
#                                                    LANE_A_RAW=1 -> 6 FAILS: `stop_lane.sh a` blind to lane a's game)
cd "$(dirname "$0")/../.."
python tools/method/stop_lane_check.py "${1:-1}"
