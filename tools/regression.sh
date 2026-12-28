#!/bin/bash
# Does everything that worked in main still work? Run before anything is merged or pushed into main (the user, 2026-12-28).
#   tools/regression.sh origin/pr9        a branch, pull request or commit
#   GAMES=4 tools/regression.sh <ref>     four games at once: only when the user allows more than two
#   KEEP=1 tools/regression.sh <ref>      leave the work copy standing afterwards
#   LIST=l9_start,save tools/regression.sh <ref>    only these (to try the script itself)
# 1. No old test may be gone from the new version.
# 2. The old features' tests (test_plan.sh REGRESSION) run on the new version, GAMES at once (two).
# 3. Whatever fails there runs once more on it, and on main: failing twice on the new version and not on main = BROKEN
#    BY IT; on main too = it was so before; only once = now and then, named but not counted.
# Exit code: 0 nothing lost, 1 something lost, 2 it could not be judged (a run broke off, a wrong name).
# Each version has its own copy beside main (../regress_new, ../regress_old), so main's folder and saves are not touched.
cd "$(dirname "$0")/.." || exit 2
HERE="$PWD"
REF="$1"
NEW="$(git rev-parse --verify -q "$REF^{commit}")" || { echo "no such version: $REF"; exit 2; }
OLD="$(git rev-parse --verify -q "${BASE:-origin/main}^{commit}")" || exit 2
. tools/test_plan.sh
LIST="${LIST:-$REGRESSION}"
OUT="$HERE/appdata/regression"
rm -rf "$OUT"; mkdir -p "$OUT"
echo "Regression: $(git log -1 --format='%h %s' "$NEW") against main $(git log -1 --format=%h "$OLD")"

# 1. the tests by name, in both versions
names() {
	git show "$1:FindingNaresh/scripts/dev/PlayTest.gd" | sed -n 's/^func t_\([a-z0-9_]*\)(.*/\1/p'
	git ls-tree --name-only "$1" FindingNaresh/scripts/dev/tests/ | sed -n 's/.*\/\([a-z0-9_]*\)\.gd$/\1/p'
}
gone=$(comm -23 <(names "$OLD" | sort -u) <(names "$NEW" | sort -u) | tr '\n' ' ')
[ -n "$gone" ] && echo "GONE from the new version: $gone" || echo "No old test is gone."

copy() {        # copy <folder> <commit>: a work copy that can run the game
	[ -e "../$1" ] && { echo "../$1 stands there already: look at it and take it away first"; return 1; }
	git worktree add --detach "../$1" "$2" > /dev/null 2>&1 || return 1
	cp -l tools/godot/*.exe "../$1/tools/godot/" && cp -r FindingNaresh/.godot "../$1/FindingNaresh/"
	"../$1/tools/run_game.sh" --headless --import > "$OUT/$1_compile.log" 2>&1
	! grep -q "SCRIPT ERROR" "$OUT/$1_compile.log" || { echo "$1 does not compile, see $OUT/$1_compile.log"; return 1; }
}
away() { [ -n "$KEEP" ] || git worktree remove --force "../$1" 2> /dev/null; }

run() {         # run <folder> <lane or ""> <gym|list>: one line per failed check into $OUT/<folder>.fails
	local lane="$2" gym="${3%%|*}" list="${3#*|}" data
	data="../$1/appdata/playtest${lane:+_$lane}/runs"
	LANE="$lane" GYM="$gym" NO_CHECK=1 TIMEOUT=1800 "../$1/tools/run_test.sh" "$list" >> "$OUT/$1${lane:+_$lane}.log" 2>&1
	local code=$?
	# frame rate says nothing with several games at once (measure it alone, `lag`). Numbers differ from run to run: a check is known by its words
	awk -F'\t' '$1 == "fail" && tolower($4) !~ /fps|frame rate/ { split($2, k, "|"); t = $4; gsub(/[0-9.]+/, "#", t); print k[1] "|" $3 "\t" t }' "$data/progress.txt" >> "$OUT/$1.fails"
	[ $code -le 1 ] || echo "$gym|$list (code $code)" >> "$OUT/$1.broke"
	for l in "$data"/seg_*.log; do grep -h "SCRIPT ERROR" "$l" | sort -u | sed "s/^/$gym|script\t/" >> "$OUT/$1.fails"; done
}

lanes() {       # lanes <folder>: the lines on stdin, each to the next game that is free
	touch "$OUT/$1.fails"
	local todo="$OUT/todo"; rm -rf "$todo"; mkdir -p "$todo"
	awk -v d="$todo" '{ printf "%s", $0 > sprintf("%s/%03d", d, NR) }'
	local g
	for g in $(seq 1 "${GAMES:-2}"); do
		( for f in "$todo"/*; do mv "$f" "$f.$g" 2> /dev/null && run "$1" "r$g" "$(cat "$f.$g")" < /dev/null; done ) &
	done
	wait
}

# 2. the new version
copy regress_new "$NEW" || { away regress_new; exit 2; }
echo "$LIST" | tr ' ' '\n' | sed '/^$/d; /|/!s/^/|/' | lanes regress_new
sort -u -o "$OUT/regress_new.fails" "$OUT/regress_new.fails"

# 3. what failed, on main
if [ -s "$OUT/regress_new.fails" ]; then
	copy regress_old "$OLD" || { away regress_old; away regress_new; exit 2; }
	again=$(cut -f1 "$OUT/regress_new.fails" | grep -v '|script$' | sort -u)
	if [ -n "$again" ]; then
		echo "$again" | lanes regress_old
		mv "$OUT/regress_new.fails" "$OUT/first.fails"
		echo "$again" | lanes regress_new
		grep '|script' "$OUT/first.fails" >> "$OUT/regress_new.fails"
		sort -u -o "$OUT/regress_new.fails" "$OUT/regress_new.fails"
	fi
	sort -u -o "$OUT/regress_old.fails" "$OUT/regress_old.fails" 2> /dev/null || touch "$OUT/regress_old.fails"
	away regress_old
fi
away regress_new

touch "$OUT/regress_old.fails"
lost=$(comm -23 "$OUT/regress_new.fails" "$OUT/regress_old.fails")
once=$([ -f "$OUT/first.fails" ] && comm -23 "$OUT/first.fails" "$OUT/regress_new.fails")
before=$(comm -12 "$OUT/regress_new.fails" "$OUT/regress_old.fails")
{
	echo "==== REGRESSION $(git log -1 --format=%h "$NEW") ===="
	[ -n "$gone" ] && echo "Old tests gone: $gone"
	[ -n "$lost" ] && echo "BROKEN BY IT:" && echo "$lost" | sed 's/^/  /'
	[ -n "$before" ] && echo "Failing in main too:" && echo "$before" | sed 's/^/  /'
	[ -n "$once" ] && echo "Failed once, passed the second time:" && echo "$once" | sed 's/^/  /'
	cat "$OUT"/*.broke 2> /dev/null | sed 's/^/BROKE OFF, not judged: /'
	[ -z "$gone$lost" ] && [ -z "$(cat "$OUT"/*.broke 2> /dev/null)" ] && echo "Nothing lost."
} | tee "$OUT/result.txt"
[ -n "$gone$lost" ] && exit 1
[ -n "$(cat "$OUT"/*.broke 2> /dev/null)" ] && exit 2
exit 0
