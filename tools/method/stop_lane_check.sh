#!/usr/bin/env bash
# Adoption B3 (2026-12-03): the stop script + WALK END line checks (details: tools/method/stop_lane_check.py).
#   tools/method/stop_lane_check.sh 1|2|3|4         (plants: STOP_LANE_OLD=1 -> 1 FAILS; END_LINE_OFF=1 -> 2 FAILS)
cd "$(dirname "$0")/../.."
python tools/method/stop_lane_check.py "${1:-1}"
