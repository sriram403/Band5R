"""The guard and the user's own game (2026-12-23), offline, under a second.
python tools/method/guard_check.py -> exit 0 when all hold."""
import sys

import godot_guard as g

root = g.ROOT.replace("\\", "/")
exe = root + "/tools/godot/Godot_v4.7.1-stable_win64.exe --path " + root + "/FindingNaresh"
player = "11\t" + exe
walk_a = "12\t" + exe + " -- --playtest=live --lane="
walk_b = "13\t" + exe + " -- --playtest=live --lane=b"
test_a = "14\t" + exe + " -- --playtest=mood"
checks = {
    "the user's game is never a lane's game": g.mine([player], "") == [],
    "a stop beside the user's game names only the walk": g.mine([player, walk_a], "") == [walk_a],
    "a test in lane a is found": g.mine([player, test_a], "") == [test_a],
    "lane b is found": g.mine([player, walk_b], "b") == [walk_b],
    "the user's game still counts towards two at most": len(g.games([player, walk_b])) == 2,
}
for name, ok in checks.items():
    print(("PASS  " if ok else "FAIL  ") + name)
sys.exit(0 if all(checks.values()) else 1)
