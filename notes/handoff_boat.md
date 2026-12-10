# Hand-over: puzzle #11, The upturned boat at Bessi beach (2026-12-10)

**The user picked A (2026-12-10 12:34 IST): Puzzle #10 ("The store shutter" / "Chai for the Shutter") is approved, merged into `main` (`60d10cd`), and pushed; Puzzle #11 ("The upturned boat" / N2 at Bessi beach) is the next part of the game, in its own fresh Gemini 4 Neon (high) thread.**

## 1. Load these skills FIRST (before reading project files or doing any work)
Full paths:
- `D:\mine\Agentics\Skills\skills\project-memory\SKILL.md` (notes, one fresh child per small job, **half-hour** plain-words report, always name launcher path)
- `D:\mine\Agentics\Skills\skills\game-dev\SKILL.md` (§1.2 three-gate proposal -> role view -> build; §1.3 hand-over with clickable launcher path; §2 design principles; §3 make it work first)
- `D:\mine\Agentics\Skills\skills\testing-and-verification\SKILL.md` (watch every run, resume from failed step, planted bugs, video check)
- `D:\mine\Agentics\Skills\skills\first-principles-solving\SKILL.md` (core problem, delete before adding, loops -> brainstorm)
- `D:\mine\Agentics\Skills\skills\me\SKILL.md` (plain words, no technical detail to user — except clickable launcher/file paths to test — no emoji, A / B choices in one marked block)
Catalog of the rest: `D:\mine\Agentics\Skills\README.md`.

## 2. What is true now
- `main` (`D:\mine\Agentics\T3_Code_Works\FindingNaresh\main`, branch `main`) is clean, compiles with 0 script errors, and is synced with GitHub (`origin/main`). Temporary worktree `../shutter` (`g19`) has been removed cleanly.
- Puzzles done and pushed: #1 water works, #2 windmill, #3 barn maze, #4 lookout boards, #5 ramp jump, #6 ghat pace notes, #7 coast watchtower, #8 The photo at Bessi beach, #9 The Five Roses at Bessi beach, **#10 The store shutter / Chai for the Shutter at Bessi beach** (`60d10cd`, 11/11 planted-bug proofs PROVED, 8/8 Bessi regression suite PASS, unbroken `01:12` video, user play-tested & picked A).
- **Next puzzle: #11 The upturned boat (N2, at Bessi beach sand `BOAT_Z = 585.0`, right after unpacking the torch batteries in #10).**
  - Scope of #11: Naresh's second teaching puzzle (N2) — freeing the full blue fuel drum trapped under a heavy upturned fishing boat on Bessi sand (`BOAT_Z = 585.0`, right beside the surf / waterline) so you have fuel for the stormy coast road north! Teaches Naresh's `"work it"` / pushing command (and his classic mistake: pushing from the *wrong* side first until corrected!), then loading/using the fuel drum and handing off cleanly into **the Storm / Return road north (`storm` / #12 Fishing Village)**!
  - Preserve ALL existing `#8`, `#9`, and `#10` tests (`photo8_world`, `photo8_mech`, `roses9_world`, `roses9_mech`, `shutter10_world`, `shutter10_mech`, `shutter`, `bessi_jumps`, `step_jumps`) and keep the storm hand-off clean!
- Existing first-build code in `main`:
  - `FindingNaresh/scripts/world/BessiTasks.gd` (`_boat()`, `boat`, `boat_body`, `drum`, `naresh_wrong`, `_slide_off()`, `_drum_free()`, `_n2()`, `_sync_boat()`)
  - `FindingNaresh/scripts/world/Bessi.gd` (rolling evening surf `SURF_PERIOD`, waterline `shore_x(z)`, `bessi_van_park`, masted boat `"07"` at `z ~ 599` — watch clearance around `BOAT_Z = 585.0`!)
  - `FindingNaresh/scripts/items/FuelDrum.gd` & `FindingNaresh/scripts/items/Carryable.gd` (two-player heavy carry + solo TAB partner step-along built in #10!)
  - `FindingNaresh/scripts/naresh/Naresh.gd` (command wheel `V / D-Up`, `"work"` job, speech, follow, whistle)
  - `FindingNaresh/scripts/dev/DevMenu.gd` (`PUZZLES` row 11 `"The upturned boat"`, story step `"drum"`)
  - `FindingNaresh/scripts/dev/PlayTest.gd` (`t_boat`, `t_step_jumps`, Bessi journey N2 block)
- Design sources (read before proposing):
  - `D:\mine\Agentics\T3_Code_Works\FindingNaresh\main\CLAUDE.md` / `AGENTS.md` (all project rules)
  - `D:\mine\Agentics\T3_Code_Works\FindingNaresh\main\design\BEAT_CHART.md` (30:00–31:00: N2 upturned boat -> the storm!)
  - `D:\mine\Agentics\T3_Code_Works\FindingNaresh\main\design\BESSI.md`
  - `D:\mine\Agentics\T3_Code_Works\FindingNaresh\main\design\PUZZLE_CHANGES.md` (check #1–#10 so #11 repeats NONE of them!)
  - `D:\mine\Agentics\T3_Code_Works\FindingNaresh\main\design\PUZZLES.md`
  - `D:\mine\Agentics\T3_Code_Works\FindingNaresh\main\notes\TESTING_METHOD.md`
  - `D:\mine\Agentics\T3_Code_Works\FindingNaresh\main\notes\ROUGH_NOTES.md` (last ~20 mistake-log entries)
  - `D:\mine\Agentics\T3_Code_Works\FindingNaresh\main\notes\TODO.md` ("Right now")

## 3. Roles (Gemini 4 Neon, high — same clean 4-job flow that finished #9 in ~1 h 19 min and #10 in ~1 h 35 min)
- **You (Gemini 4 Neon, high, main thread):** referee, design/propose to the user, inspect EVERY screenshot & video frame grid critically, manage notes.
- **Your builders:** fresh Gemini 4 Neon (high) children (`invoke_subagent` `TypeName: "self"`, `Model: "inherit"`), one small job each (~20–35 min) from its own task file in `notes/boat/`. Build in a dedicated clean worktree/branch on `D:` from `main` (e.g. `D:\mine\Agentics\T3_Code_Works\FindingNaresh\boat` on branch `g20`, with `tools/godot` + `FindingNaresh/.godot` copied — NEVER work directly on `main` while building, and NEVER put worktrees/temp data on `C:`!).

## 4. The job (strict three-gate order, `game-dev` §1.2)
1. **Inspect what is already built (before proposing!):**
   - Run one short watched live look at Bessi's upturned boat (`DevMenu -> Puzzles -> 11. The upturned boat`, staying behind windows, muted, nothing on C:, clean `--quit`) and take player-height pictures of the jump arrival & van placement, the upturned boat on the sand (and how close it sits to #8's surf & boat `"07"`), Naresh pushing from the wrong side, commanding him again to push together, the boat sliding off, the blue fuel drum underneath, and carrying/using the drum!
   - Note honestly what works today and what is rough, bare, boxy, broken by #8/#9/#10 changes (e.g. van placement on sand/promenade vs south car park, solo one-keyboard 3-person pushing usability!), or trivial/repeating #1–#10.
2. **Gate 1 — The Proposal (to the user):**
   - Write `## 11. The upturned boat (Bessi beach): *proposed*` in `design/PUZZLE_CHANGES.md` and send a short, plain-words summary (with 1–2 pictures of what's built today, repeats flagged against #1–#10, hardest 10 / 10 version first, both players + Naresh busy on foot with real mistakes & consequences, S1–S4 extra ideas, ONE marked `Your call:` A/B block with picks).
   - **WAIT for the user's answers before writing Gate 2.**
3. **Gate 2 — The Role View (after Gate 1 is accepted):**
   - One section per job title (what we'll do + numbered questions with picks + how it's tested) + test plan & speed table + rough build time. Look polish waits for the polish stage.
   - **WAIT for the user's OK before building.**
4. **Gate 3 — Build & Prove (after Gate 2 is agreed):**
   - Build in a dedicated worktree on `D:` (`..\boat`, branch `g20`) via fresh small Gemini 4 Neon (high) children (~20–35 min each).
   - Make it work first, polish later; park non-blocking nits in `notes/POLISH.md`.
   - Prove every new mechanic with its own check + planted bug (`Plant.gd`, every plant FAILING only its named check, clean PASS) + verify `#8`, `#9`, and `#10` (`photo8_world`, `photo8_mech`, `roses9_world`, `roses9_mech`, `shutter10_world`, `shutter10_mech`, `shutter`, `bessi_jumps`, `step_jumps`) stay green!
   - Record one unbroken fresh 25 fps clean walk (`tools/record_walk.sh`, opening F1 menu trimmed), inspect EVERY frame grid yourself, and send the video + `MM:SS` timestamps + **the exact clickable `Play.bat` path in `..\boat` and a short plain play-test guide** to the user before any merge/push!

## 5. Rules that bite here
- **Talk to the user:** plain everyday words, **NO technical detail** (no file, function, branch, commit, or tool names) — **EXCEPT always give the exact clickable launcher / folder path (`Play.bat`) to play-test what you built!** — **NO emoji**, every update opens with **time left on the current task** + model & level, choices in ONE marked **`Your call:`** block (A / B + pick).
- **Half-hour report while working** (the user's rule, 2026-12-08): every **30 minutes** on any job over 30 min, 3–5 plain bullets (`Past half hour -> Now -> Next half hour -> Need from you`). Use `schedule` (1800 s) so you never miss it!
- **GitHub push account:** `gh` may have `sriram-lexbolt` active; switch to `sriram403` (`gh auth switch --user sriram403`) before pushing to `sriram403/Band5R.git` and switch back afterward!
- **Watch every run** while it runs; **resume from the failed step**; **test bench after 2–3 failed fixes**.
- **No merge into `main`, no push, no deletes without user OK** (commit by exact file name `git add -- <files>` with `Co-Authored-By: Gemini 4 Neon <noreply@google.com>`).
- **Nothing on C:.** Keep `TODO.md`, `ROUGH_NOTES.md`, `CHANGE_LEDGER.md`, `POLISH.md`, and this file's LIVE STATUS current.

# LIVE STATUS (2026-12-10 12:36 IST): handed off to fresh Gemini 4 Neon (high) thread for Puzzle #11 ("The upturned boat"); nothing running
- Next action: load the 5 skills in §1, read §2's notes + `BessiTasks.gd` (`_boat` / `_n2`) / `DevMenu.gd` row 11 / `PlayTest.gd` `t_boat`, run one short watched live inspection of what's already built for "The upturned boat", and present Gate 1 (the 10 / 10 proposal) to the user.
