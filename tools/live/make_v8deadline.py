"""v8 fix round (GPT results audit #9): a busy PC must not fail a step whose GAME time is fine.
python tools/live/make_v8deadline.py -> tools/live/v8deadline.json
Step 1 arms a watched expect (true 1.2 game s after a mark, 2 s to do it); step 2 stalls the whole game for 3 s of wall
time (the test-only `stall`: no game time passes), then waits 1.5 game s. Clean: PASS (1.2 game s < 2). Planted
`wall_deadline` (the old max(wall, game) deadline): FAIL, the 3 s stall alone passes the 2 s. Step 3 needs that watch:
its own time counts the needs wait (the timer starts before it). No jump: the world as the game starts. 1x."""
import json
import os

steps = [
    {"name": "1 a game-time mark; a watch for 1.2 game s after it (2 s allowed)", "max": 20,
     "do": [{"do": "eval", "expr": "v8_mark()"}],
     "expect": [{"name": "1.2 game s since the mark", "expr": "v8_since() > 1.2", "within": 2, "watch": True}]},
    {"name": "2 a busy PC: the game held 3 s of wall time, then 1.5 game s", "max": 20,
     "do": [{"do": "stall", "ms": 3000}, {"do": "wait", "s": 1.5}],
     "expect": [{"name": "the stall is over", "expr": "true", "within": 2}]},
    {"name": "3 needs the watch", "max": 20, "needs": ["1.2 game s since the mark"],
     "do": [{"do": "wait", "s": 0.2}],
     "expect": [{"name": "after the needs", "expr": "true", "within": 2}]},
]
walk_def = {"name": "v8deadline", "tspeed": 1, "setup": [], "steps": steps}
out = os.path.join(os.path.dirname(os.path.abspath(__file__)), "v8deadline.json")
with open(out, "w", encoding="utf-8") as f:
    json.dump(walk_def, f, indent=1)
print(out, len(steps), "steps")
