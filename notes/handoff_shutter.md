# Hand-over: puzzle #10, The store shutter at Bessi beach (2026-12-09)

**The user picked A (2026-12-09 21:29 IST): Puzzle #9 ("The Five Roses") is approved, merged into `main` (`c126924`), and pushed; Puzzle #10 ("The store shutter" / N1 at Bessi beach) is the next part of the game, in its own fresh Gemini 4 Neon (high) thread.**

## 1. Load these skills FIRST (before reading project files or doing any work)
Full paths:
- `D:\mine\Agentics\Skills\skills\project-memory\SKILL.md` (notes, one fresh child per small job, **half-hour** plain-words report, always name launcher path)
- `D:\mine\Agentics\Skills\skills\game-dev\SKILL.md` (§1.2 three-gate proposal -> role view -> build; §1.3 hand-over with clickable launcher path; §2 design principles; §3 make it work first)
- `D:\mine\Agentics\Skills\skills\testing-and-verification\SKILL.md` (watch every run, resume from failed step, planted bugs, video check)
- `D:\mine\Agentics\Skills\skills\first-principles-solving\SKILL.md` (core problem, delete before adding, loops -> brainstorm)
- `D:\mine\Agentics\Skills\skills\me\SKILL.md` (plain words, no technical detail to user — except clickable launcher/file paths to test — no emoji, A / B choices in one marked block)
Catalog of the rest: `D:\mine\Agentics\Skills\README.md`.

## 2. What is true now
- `main` (`D:\mine\Agentics\T3_Code_Works\FindingNaresh\main`, branch `main`) is clean, compiles with 0 script errors, and is synced with GitHub (`origin/main`, `c126924`). Both temporary worktrees `../roses` and `../roses_neon` have been removed cleanly.
- Puzzles done and pushed: #1 water works, #2 windmill, #3 barn maze, #4 lookout boards, #5 ramp jump, #6 ghat pace notes, #7 coast watchtower, #8 The photo at Bessi beach, **#9 The Five Roses at Bessi beach** (`c126924`, 12/12 planted-bug proofs PROVED, 0 regressions, unbroken `01:58` video, user play-tested `"all good, ur pics"`).
- **Next puzzle: #10 The store shutter (N1, at Bessi beach promenade `STORE_Z = 700.0`, right after Naresh finishes packing up in #9).**
  - Scope of #10: Naresh's first teaching puzzle (N1) — getting the heavy box of torch batteries for the dark road out of Bessi Stores, whose heavy corrugated shutter only stays up while someone holds its outside handle, so you command Naresh (`V / D-Up`) to hold the shutter while both players crouch under to grab the two-person battery box — and the first time you are both inside, Naresh gets distracted by his "friend" and lets go, shutting you in before opening it again!
  - Keep **#11 (The upturned boat / N2)** (`BessiTasks.gd`, `BOAT_Z = 585.0`) separate while making sure #10 hands cleanly into #11 and preserves `boat` tests!
- Existing first-build code in `main`:
  - `FindingNaresh/scripts/world/BessiTasks.gd` (`_store()`, `shutter`, `handle`, `box`, `inside_box`, `n1_slip`, `batteries_got`)
  - `FindingNaresh/scripts/world/Bessi.gd` (promenade stall row with `z = 686..714` intentionally reserved for `BatteryStore`!)
  - `FindingNaresh/scripts/naresh/Naresh.gd` (command wheel `V / D-Up`, `"hold"` job, speech, follow)
  - `FindingNaresh/scripts/items/BatteryPack.gd` & `FindingNaresh/scripts/items/Carryable.gd` (two-player heavy carry)
  - `FindingNaresh/scripts/dev/DevMenu.gd` (`PUZZLES` row 10 `"The store shutter"`, story step `"batteries"`)
  - `FindingNaresh/scripts/dev/PlayTest.gd` (`t_shutter`)
- Design sources (read before proposing):
  - `D:\mine\Agentics\T3_Code_Works\FindingNaresh\main\CLAUDE.md` / `AGENTS.md` (all project rules)
  - `D:\mine\Agentics\T3_Code_Works\FindingNaresh\main\design\BEAT_CHART.md` (29:00–30:00: N1 store shutter + N2 upturned boat)
  - `D:\mine\Agentics\T3_Code_Works\FindingNaresh\main\design\BESSI.md`
  - `D:\mine\Agentics\T3_Code_Works\FindingNaresh\main\design\PUZZLE_CHANGES.md` (check #1–#9 so #10 repeats NONE of them!)
  - `D:\mine\Agentics\T3_Code_Works\FindingNaresh\main\design\PUZZLES.md`
  - `D:\mine\Agentics\T3_Code_Works\FindingNaresh\main\notes\TESTING_METHOD.md`
  - `D:\mine\Agentics\T3_Code_Works\FindingNaresh\main\notes\ROUGH_NOTES.md` (last ~20 mistake-log entries)
  - `D:\mine\Agentics\T3_Code_Works\FindingNaresh\main\notes\TODO.md` ("Right now")

## 3. Roles (Gemini 4 Neon, high — same clean 4-job flow that finished #9 in ~1 h 19 min)
- **You (Gemini 4 Neon, high, main thread):** referee, design/propose to the user, inspect EVERY screenshot & video frame grid critically, manage notes.
- **Your builders:** fresh Gemini 4 Neon (high) children (`invoke_subagent` `TypeName: "self"`, `Model: "inherit"`), one small job each (~20–40 min) from its own task file in `notes/shutter/`. Build in a dedicated clean worktree/branch on `D:` from `main` (e.g. `D:\mine\Agentics\T3_Code_Works\FindingNaresh\shutter` on branch `g19`, with `tools/godot` + `FindingNaresh/.godot` copied — NEVER work directly on `main` while building, and NEVER put worktrees/temp data on `C:`!).

## 4. The job (strict three-gate order, `game-dev` §1.2)
1. **Inspect what is already built (before proposing!):**
   - Run one short watched live look at Bessi's store shutter (`DevMenu -> Puzzles -> 10. The store shutter` / `t_shutter`, staying behind windows, muted, nothing on C:, clean `--quit`) and take player-height pictures of the store exterior on the promenade, the shutter & handle, Naresh holding the shutter, crouching inside the store, the dark interior & battery box, the slip/shut-in beat, and carrying the box out.
   - Note honestly what works today and what is rough, bare, cramped, unreadable, broken by #8/#9 changes (e.g. van placement on promenade vs south car park!), or trivial/repeating #1–#9.
2. **Gate 1 — The Proposal (to the user):**
   - Write `## 10. The store shutter (Bessi beach): *proposed*` in `design/PUZZLE_CHANGES.md` and send a short, plain-words summary (with 1–2 pictures of what's built today, repeats flagged against #1–#9, hardest 10 / 10 version first, both players + Naresh busy on foot with real mistakes & consequences, S1–S4 extra ideas, ONE marked `Your call:` A/B block with picks).
   - **WAIT for the user's answers before writing Gate 2.**
3. **Gate 2 — The Role View (after Gate 1 is accepted):**
   - One section per job title (what we'll do + numbered questions with picks + how it's tested) + test plan & speed table + rough build time. Look polish waits for the polish stage.
   - **WAIT for the user's OK before building.**
4. **Gate 3 — Build & Prove (after Gate 2 is agreed):**
   - Build in a dedicated worktree on `D:` (`..\shutter`, branch `g19`) via fresh small Gemini 4 Neon (high) children (~20–40 min each).
   - Make it work first, polish later; park non-blocking nits in `notes/POLISH.md`.
   - Prove every new mechanic with its own check + planted bug (`Plant.gd`, every plant FAILING only its named check, clean PASS) + verify `#8`, `#9`, and `#11` (`photo8_world`, `photo8_mech`, `roses9_world`, `roses9_mech`, `boat`) stay green!
   - Record one unbroken fresh 25 fps walk (`tools/record_walk.sh`, opening F1 menu trimmed), inspect EVERY frame grid yourself, and send the video + `MM:SS` timestamps + **the exact clickable `Play.bat` path in `..\shutter` and a short plain play-test guide** to the user before any merge/push!

## 5. Rules that bite here
- **Talk to the user:** plain everyday words, **NO technical detail** (no file, function, branch, commit, or tool names) — **EXCEPT always give the exact clickable launcher / folder path (`Play.bat`) to play-test what you built!** — **NO emoji**, every update opens with **time left on the current task** + model & level, choices in ONE marked **`Your call:`** block (A / B + pick).
- **Half-hour report while working** (the user's rule, 2026-12-08): every **30 minutes** on any job over 30 min, 3–5 plain bullets (`Past half hour -> Now -> Next half hour -> Need from you`). Use `schedule` (1800 s) so you never miss it!
- **GitHub push account:** `gh` may have `sriram-lexbolt` active; switch to `sriram403` (`gh auth switch --user sriram403`) before pushing to `sriram403/Band5R.git` and switch back afterward!
- **Watch every run** while it runs; **resume from the failed step**; **test bench after 2–3 failed fixes**.
- **No merge into `main`, no push, no deletes without user OK** (commit by exact file name `git add -- <files>` with `Co-Authored-By: Gemini 4 Neon <noreply@google.com>`).
- **Nothing on C:.** Keep `TODO.md`, `ROUGH_NOTES.md`, `CHANGE_LEDGER.md`, `POLISH.md`, and this file's LIVE STATUS current.

# LIVE STATUS (2026-12-10 12:27 IST): BUILT, PROVED (11/11) & RECORDED (`01:12` unbroken clean video) in `..\shutter` (`g19`); nothing running; WAITING on user review & play-test before merge/push
- Total active Gate 3 time across 4 fresh Gemini 4 Neon (high) jobs: ~1 h 35 min (Job 1 `306f489` ~22 min, Job 2 `ae18835` ~23 min, Job 3 `3c07622` ~22 min, Job 4 `aa7179c` ~20 min + referee reviews).
- Proofs: 11/11 planted bugs PROVED (`tools/method/prove_shutter10.py`), 8/8 full Bessi regression suite PASS (`photo8_world/mech`, `roses9_world/mech`, `bessi_jumps`, `shutter`, `boat`, `step_jumps`), 0 script errors.
- Clean video (F1 menu trimmed, verified via `shutter10_first_frame.jpg` + full 5x5 `shutter10_grid.jpg`): `D:\mine\Agentics\T3_Code_Works\FindingNaresh\shutter\appdata\videos\shutter10_puzzle_only.mp4` (`01:12`, 1600x900 @ 25 fps, 100% real inputs, 0 teleports).
- Play-test launcher: `D:\mine\Agentics\T3_Code_Works\FindingNaresh\shutter\Play.bat` -> `F1 -> Puzzles -> 10. The store shutter`.
- Next action: wait for user's review/play-test -> apply any tweaks OR merge `g19` into `main`, push to `sriram403/Band5R.git` (switching `gh` to `sriram403` and back to `sriram-lexbolt`), remove `..\shutter` if approved, and hand off Puzzle #11 ("The upturned boat").
