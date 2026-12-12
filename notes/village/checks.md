# #12 command playground test sheet
Use Play-Naresh.bat in dev. No existing village cases retired. Local only.
- Start at both levers. Use the winch by hand, inspect brake and add release then blue. No motion before launch.
- Watch Naresh stop at the crate. Insert move before the stalled step. Keep brake released. Resume with both human levers. Reach blue and stop.
- Reset, release brake, move crate and winch by hand. Check actual distance from west and back, both closed stops and final blue.
- Separate checks for editor takeover, retarget, capacity, suggestion, pause, stop, solo hold and save. Normal physics, no accelerated gameplay.
- Inspect both views in 1600x900 25 fps Movie Maker recording. Is feedback readable, does either player lose track of the task?

## Results on 2026-12-12, g21 2c0f235, awaiting player review

Local dev/Play-Naresh.bat opens the standalone scene. The village is unchanged.
Two human spring levers stand in for the eventual simultaneous jobs. No crane yet.
Walk.gd uses Godot key events at the same input handler. The separate scene bypasses
the main story walk driver. Run tools/run_game.sh with --resolution 1600x900
--position 4000,0 --write-movie "$PWD/appdata/videos/yard.avi" --fixed-fps 25
res://playground/Play.tscn -- --playtest=yard --yard-walk (use an absolute Windows
movie path under dev). For focused checks use --headless --max-fps 60 instead of
movie options and append --checks. Watch progress, keys and errors throughout.

| Manifest | Observed |
| --- | --- |
| Walk demo | 25 passes including movement. 0:10 blocked, 0:13 insert, 0:21 blue, 0:23 manual, 0:39 replay. |
| Walk extra | 13 passes including editor request, 12 limit, retarget, saved world, solo, wait and free stop. |
| East sees trolley | --method-fixture=yard_crop fails at y130 under the header. Clean y256, both views inspected. |

dev/appdata/videos/Naresh.mp4, 1257 frames, 50.28 s, silent. Logs in dev/appdata/yard2.log
and yard-checks.log. Manual west trip 21.9 m including demonstration stops. Recalled list
0 m from same start. First discovery still requires travel. No speed claim.
Fresh review found no blocker. Keyboard only. Walk through props, instant crate and gates,
one saved list slot in yard state. K stores, L recalls, F5 persists yard, F9 restores.
