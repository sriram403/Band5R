# Job J1p: the Unreal 5.8 preflight (a fresh Claude builder; one-time setup, outside the build caps)

## Read-only / do-not-touch (read this first)
- Work in `Z:\FindingNaresh_engine_trial\ue_yard` (the UE project + its caches; create it) and the shared trial
  folder `D:\mine\Agentics\T3_Code_Works\FindingNaresh\engine_trial\` (its own git: commit your notes / scripts
  there, `git add` by name, messages end with `Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>`). Read
  anything under `...\FindingNaresh\dev` and `...\main`; change nothing there.
- **Install nothing** (no VS / SDK / plugins from the internet; enabling UE's built-in plugins is fine). If the
  toolchain is wrong: stop step 0 after 15 min, write the exact build-tool line, take path B (spec 8).
- **Nothing on C:.** C: free right after the installs: **7.44 GB** (the baseline). Stop at once, close UE and report
  the folder if C: free < 3 GB, or > 200 MB growth in one session, or any watched folder grows > 50 MB (spec 8).
- Every UE window and game runs behind the user's windows and must not take the keyboard (the project rule; the
  user is working on this PC). Watch every run every few seconds; off plan -> stop it, look, say so.
- Do NOT read or look for the "unseen edit". Start no other agent. Python heredocs and `sed -i` are blocked.
- Skills to load first, by name: unreal-vfx (driving the UE editor: MCP server, editor Python, capture quirks),
  testing-and-verification, game-dev, project-memory.

## Toolchain facts (main thread, 2026-12-02 4:09 PM)
- Visual Studio Enterprise 2026 **18.12.1** at `D:\Core_Apps\MVS\18\Enterprise`, MSVC **14.52.37025** (the banned
  14.50.35717 is gone; 14.52 is above UE 5.8's preferred 14.50 / 14.44 lists and not on its banned list:
  `Z:\app\UE5\UE_5.8\Engine\Config\Windows\Windows_SDK.json`). The update included the Game / Unreal workload.
- Windows SDK **10.0.22621** (+ 10.0.26100) in `C:\Program Files (x86)\Windows Kits\10`.
- The VS update returned 3010 (a Windows restart suggested, not done). If the build tool fails in a way a restart
  could explain, stop and report it (the main thread asks the user).
- UE 5.8.3 at `Z:\app\UE5\UE_5.8`.

## The job
Read `D:\mine\Agentics\T3_Code_Works\FindingNaresh\dev\notes\engine_trial\spec.md` in full (incl. the REVIEW
AMENDMENTS at the end) and `review_gpt.md` beside it (binding). Do **J1p** = spec 4.1's preflight steps 0-6 in order:
step 0 the toolchain (a real C++ build of a minimal project with the build tool decides path A; a refusal -> path B,
Blueprint + editor Python + MCP), then the steps for: a saved change visible after relaunch, real input delivery
(which level: device / player controller / action; with the game window in the BACKGROUND), capture (viewport and
`-dumpmovie` destination: set or discover it), caches pointed to Z: (verify the running Zen server's real path, watch
growth DURING the session), a game beside the open editor. One working editor-control route is enough (review J1p
SIMPLIFY). Record minutes per step in `engine_trial\LEDGER.md` (J0 creates it; add your rows).

## Budget and report
- Cap **60 min** (one-time setup). Over it: stop and report; the main thread decides.
- Last message: path A or B (+ the build-tool line if B); each step pass / fail + minutes; build seconds (A); the
  input level reached; first shader compile minutes; C: free at start / end and the largest growth; every "I think"
  UE fact from the spec now checked (right / wrong).
