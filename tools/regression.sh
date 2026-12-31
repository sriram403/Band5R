#!/bin/bash
# Does everything that worked in main still work? Run before anything is merged or pushed into main (the user, 2026-12-28).
#   tools/regression.sh list17            a branch, pull request or commit
#   LIST="l9_start save" tools/regression.sh <ref>    only these tests
# 1. No old test may be gone from the new version, except those named in tools/tests.json "retired" (with the reason).
# 2. The old features' tests (tools/tests.json "old") run on the new version, all places at once, a failure twice.
# 3. What fails twice there runs on main: passing on main = BROKEN BY IT, failing there too = it was so before.
# Exit code: 0 nothing lost, 1 something lost, 2 it could not be judged. Both versions get a copy of their own beside main.
cd "$(dirname "$0")/.." || exit 2
NEW="$(git rev-parse --verify -q "$1^{commit}")" || { echo "no such version: $1"; exit 2; }
OLD="$(git rev-parse --verify -q "${BASE:-origin/main}^{commit}")" || exit 2
echo "Regression: $(git log -1 --format='%h %s' "$NEW") against main $(git log -1 --format=%h "$OLD")"
names() {
	git grep -h "^func t_" "$1" -- "FindingNaresh/scripts/dev/PlayTest*.gd" | sed -n 's/^func t_\([a-z0-9_]*\)(.*/\1/p'
	git ls-tree --name-only "$1" FindingNaresh/scripts/dev/tests/ | sed -n 's/.*\/\([a-z0-9_]*\)\.gd$/\1/p'
}
retired() { python -c "import json; print('\n'.join(json.load(open('tools/tests.json'))['retired']))" | tr -d '\r'; }
gone=$(comm -23 <(names "$OLD" | sort -u) <( (names "$NEW"; retired) | sort -u) | tr '\n' ' ')
[ -n "$gone" ] && echo "GONE from the new version: $gone" || echo "No old test is gone."
away() { git worktree remove --force "../$1" 2> /dev/null; git branch -D "$1" > /dev/null 2>&1; }
failed() { python -c "import json, sys; print(' '.join(t['test'] for t in json.load(open(sys.argv[1])) if not t['ok']))" "../$1/appdata/t/result.json" | tr -d '\r'; }
for c in regress_new regress_old; do [ -e "../$c" ] && { echo "../$c stands there already: look at it and take it away first"; exit 2; }; done
trap 'away regress_new; away regress_old' EXIT
python tools/t.py --copy ../regress_new regress_new "$NEW" || exit 2
python tools/t.py --root=../regress_new ${LIST:-old}
bad=$(failed regress_new) || exit 2
lost=""
if [ -n "$bad" ]; then
	# a test main does not have yet has nothing to be compared with: it fails, but nothing old is lost
	had=" $(names "$OLD" | sort -u | tr '\n' ' ') "
	both=""
	for t in $bad; do n=${t#*/}; case "$had" in *" ${n%%:*} "*) both="$both $t" ;; *) echo "NEW TEST, FAILING: $t" ;; esac; done
	bad=$both
fi
if [ -n "$bad" ]; then
	echo "== the same on main: $bad"
	python tools/t.py --copy ../regress_old regress_old "$OLD" || exit 2
	python tools/t.py --root=../regress_old $bad
	before=" $(failed regress_old) " || exit 2
	for t in $bad; do case "$before" in *" $t "*) echo "Failing in main too: $t" ;; *) lost="$lost $t" ;; esac; done
fi
[ -n "$lost" ] && echo "BROKEN BY IT:$lost"
[ -z "$gone$lost" ] && echo "Nothing lost." || exit 1
