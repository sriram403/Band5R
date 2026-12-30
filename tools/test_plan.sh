# The play-test plans, shared by tools/run_test.sh (Windows, a window) and
# tools/run_test_headless.sh (Linux, no window: GitHub). One source, so the
# two can't drift apart. `test_plan <name>` prints one line per game process:
# "<gym>|<scenarios>" (an empty gym is the game world).
#
#   (none), smoke   ~3 min: the controls in the base gym, one short world check
#                   per system. After a fix, with the scenarios for the change.
#   set:opening     the two-player opening, all four runs
#   set:gyms        every mechanic's test map
#   set:puzzles     the way-out puzzles in the world
#   set:creatures   the stealth and creature gyms, the ghat, the watchtower
#   set:driving     the base gym's driving, the long drives and the way out
#   set:world       the world checks (the old Quick list)
#   set:bessi       Bessi beach and the roses (Milestone E)
#   set:return      the return (Milestone F): the storm gym and every return place
#                   (the whole return driven end to end, `return_run`, is in full)
#   set:world_full  the world part of full alone (the long drives and every
#                   world check), e.g. after a crash in it
#   full            everything: before a push or a hand-over, and on GitHub
#   a,b,c           these scenarios (in the world, or in $GYM), in this order, split
#                   into game launches that can't disturb each other (split_list)
#   quick           the old name: now the same as smoke

# Where the scenarios are written. (tools/rig/rig_watch.py sources this file
# with `sh -c` from the project's root: $0 is no path then.)
PT_DIR="$(dirname "$0")/../FindingNaresh/scripts/dev"
[ -d "$PT_DIR" ] || PT_DIR=FindingNaresh/scripts/dev

# What must still work before anything goes into main (tools/regression.sh; the user, 2026-12-28): the start up to the
# windmill, the part being polished now; later puzzles come in when their turn comes. "<gym>|<scenarios>", one word per launch. A finished feature adds its test here; none is taken out unasked.
REGRESSION="base|smoke |roadworks,house_world,traffic_world,audio,mirrors,map,climb,look,cab,pad |opening |l9_tape,l9_brace,l9_start |l8_pour,l8_tools,l10_back |l8_map,l10_phone,l10_journal
|l11_roses |l11_petals,windmill |r4_story,r5_whole |r7_beside,l7_obey |l8_ui,l8_looks |title |save
|l13_menu |l13_home1 |l13_home2 |l13_out |l13_van |l13_hands |l13_nails |l13_hold |l13_traffic sledge|l13_sledge
|l14_yard |l14_keys |l14_van |l14_guide |l14_fuel |l14_crossing |l14_jam1 |l14_nails_busy traffic_yard|l14_talk
|l15_phone traffic_yard|l16_mirrors"

# Lists that are written in PlayTest.gd, not scenarios of their own.
PRESETS="smoke quick gym_quick full live"

test_plan() {
	if [ -n "$GYM" ]; then
		split_list "$GYM" "${1:-quick}"
		return
	fi
	case "$1" in
	""|smoke|quick)
		echo "base|smoke"
		echo "|smoke" ;;
	set:opening)
		echo "|opening"
		echo "|opening_save"
		echo "|opening_p2"
		echo "|opening_skip"
		echo "|opening_full" ;;
	set:gyms)
		echo "tagging|tagging"
		echo "binoculars|binoculars"
		echo "stealth|stealth,taken,hiding"
		echo "creature|van"
		echo "naresh|naresh"
		echo "photo|photo_gym"
		echo "storm|storm_gym"
		echo "traffic|traffic,lorry"
		echo "house|house"
		echo "tyre|tyre"
		echo "base|gym_quick" ;;
	set:puzzles)
		echo "|windmill,waterworks,power,ramp,ramp_edges,ramp_wedge,maze,relay,relay_kb,bino_zoom,snowball" ;;
	set:creatures)
		echo "stealth|stealth,taken,hiding"
		echo "creature|van"
		echo "|ghat,ghat_menu,tower" ;;
	set:driving)
		echo "base|gym_quick"
		echo "|journey,routes,way_out" ;;
	set:world)
		echo "|quick" ;;
	set:bessi)
		echo "photo|photo_gym"
		echo "|beach,photo,photo8_world,photo8_mech,roses,evidence,bessi_jumps,shutter,shutter10_world,shutter10_mech,boat,boat11_world,boat11_mech,storm,storm_road,step_jumps"
		echo "|bessi_save" ;;
	set:return)
		echo "storm|storm_gym"
		echo "|storm_road,decoy,saltpans,swing,tunnel,mast,home"
		echo "|decoy_save" ;;
	set:world_full)
		echo "|full" ;;
	full)
		test_plan set:opening
		test_plan set:gyms
		echo "|bessi_save"
		echo "|decoy_save"
		echo "|bessi_run"
		echo "|return_run"
		echo "|routes,way_out"
		echo "|full" ;;
	*)
		split_list "" "$1" ;;
	esac
}

# One line per game launch for a comma list, in the asked order. Alone in a
# launch: every opening* (it puts the whole game in opening mode), story, title,
# and whatever reloads the scene (nothing after it would run; found in
# PlayTest.gd by its `PlayTest.resume = `). save goes last. The rest share one.
split_list() {
	awk -v gym="$1" -v list="$2" '
	/^(static )?func / { f = $0; sub(/^(static )?func (t_)?/, "", f); sub(/\(.*/, "", f) }
	/PlayTest\.resume = "[a-z]/ { alone[f] = 1 }
	END {
		alone["story"] = alone["title"] = 1
		n = split(list, a, /[, ]+/)
		for (i = 1; i <= n; i++) {
			s = a[i]
			if (s == "" || seen[s]++) continue
			if (s == "save") last = 1
			else if (s in alone || s ~ /^opening/) line[++m] = s
			else if (shared) line[shared] = line[shared] "," s
			else line[shared = ++m] = s
		}
		if (last) line[++m] = "save"
		for (i = 1; i <= m; i++) print gym "|" line[i]
	}' "$PT_DIR"/PlayTest*.gd
}

# The names in the plan lines on stdin that no PlayTest script has.
unknown_names() {
	awk -v presets="$PRESETS" -v files="$(cd "$PT_DIR/tests" 2>/dev/null && ls *.gd 2>/dev/null | tr '\n' ' ')" '
	BEGIN { n = split(presets, p, " "); for (i = 1; i <= n; i++) preset[p[i]] = 1
		n = split(files, p, " "); for (i = 1; i <= n; i++) { sub(/\.gd$/, "", p[i]); have[p[i]] = 1 } }
	!asked { if (/^func t_[a-z0-9_]+\(/) { sub(/^func t_/, ""); sub(/\(.*/, ""); have[$0] = 1 }; next }
	{
		sub(/^[^|]*\|/, "")
		n = split($0, a, ",")
		for (i = 1; i <= n; i++)
			if (!(a[i] in have) && !(n == 1 && a[i] in preset)) print a[i]
	}' "$PT_DIR"/PlayTest*.gd asked=1 -
}

# not_done <progress file>: what the plan lines on stdin asked for that has no
# `done` line there. What a preset asks for is in the `plan` line the game writes.
not_done() {
	awk -F'\t' -v presets="$PRESETS" '
	BEGIN { n = split(presets, p, " "); for (i = 1; i <= n; i++) preset[p[i]] = 1 }
	!asked { if ($1 == "plan") plan[$2] = $3; if ($1 == "done") finished[$2, $3] = 1; next }
	{
		want = $0
		sub(/^[^|]*\|/, "", want)
		if (want in preset) {
			if (plan[$0] == "") { print want " (never said what it runs)"; next }
			want = plan[$0]
		}
		n = split(want, a, ",")
		for (i = 1; i <= n; i++) if (!(($0, a[i]) in finished)) print a[i]
	}' "$1" asked=1 -
}

# stdin's lines as "a, b, c"
in_a_line() { awk '{ printf "%s%s", (NR > 1 ? ", " : ""), $0 } END { if (NR) print "" }'; }
