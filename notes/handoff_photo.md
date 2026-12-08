# Hand-over: puzzle #8, the photo at Bessi beach (2026-12-05)

**The user picked A, A (2026-12-05 13:14 IST): puzzle #8 ("The photo" at Bessi beach) is the next part of the game, in its own fresh Gemini 4 Neon (high) thread.**
(B was #12 the fishing village. Kept for later.)

## 1. Load these skills FIRST (before reading project files or doing any work)
Full paths:
- `D:\mine\Agentics\Skills\skills\project-memory\SKILL.md` (notes, one fresh child per small job, hourly report)
- `D:\mine\Agentics\Skills\skills\game-dev\SKILL.md` (§1.2 three-gate proposal -> role view -> build; §2 design principles; §3 make it work first)
- `D:\mine\Agentics\Skills\skills\testing-and-verification\SKILL.md` (watch every run, resume from failed step, planted bugs, video check)
- `D:\mine\Agentics\Skills\skills\first-principles-solving\SKILL.md` (core problem, delete before adding, loops -> brainstorm)
- `D:\mine\Agentics\Skills\skills\me\SKILL.md` (plain words, no technical detail to user, no emoji, A / B choices in one marked block)
Catalog of the rest: `D:\mine\Agentics\Skills\README.md`.

## 2. What is true now
- `main` (`D:\mine\Agentics\T3_Code_Works\FindingNaresh\main`, branch `main`) is clean, compiles with 0 script errors, and is pushed to GitHub (`origin/main`).
- Puzzles done and pushed: #1 water works, #2 windmill, #3 barn maze, #4 lookout boards, #5 ramp jump (lift bridge cut), #6 ghat pace notes, #7 coast watchtower (all 18 steps passed fresh + recorded video approved and merged 2026-12-05).
- **Next puzzle: #8 The photo (at Bessi beach).** Right after #8 is #9 The Five Roses (at the same Bessi beach photo spot — keep #8 cleanly scoped to the photo puzzle, and note how it hands straight into #9 without stealing #9's beat).
- Existing first-build code in `main`:
  - `FindingNaresh/scripts/world/Bessi.gd`
  - `FindingNaresh/scripts/world/BessiTasks.gd`
  - `FindingNaresh/scripts/core/PhotoCamera.gd`
  - `FindingNaresh/scripts/dev/DevMenu.gd` (`PUZZLES` row "The photo": story step `"photo"`, `"Only P2 has the photo: find where it was taken."`)
- Design sources (read before proposing):
  - `D:\mine\Agentics\T3_Code_Works\FindingNaresh\main\CLAUDE.md` / `AGENTS.md` (all project rules)
  - `D:\mine\Agentics\T3_Code_Works\FindingNaresh\main\design\BEAT_CHART.md` (24:00, "Bessi beach": empty promenade, stall lights on, boats, the memorial; **The photo**: find where Naresh's photo was taken using binoculars + tags; leads into smoke rolling in and the Five Roses rising)
  - `D:\mine\Agentics\T3_Code_Works\FindingNaresh\main\design\PUZZLE_CHANGES.md` (see #7's format as the reference example for proposal + role view + testing table; check earlier puzzles so #8 repeats none of them)
  - `D:\mine\Agentics\T3_Code_Works\FindingNaresh\main\design\PUZZLES.md` (catalogue + rules)
  - `D:\mine\Agentics\T3_Code_Works\FindingNaresh\main\notes\TESTING_METHOD.md` (watched runs, staged resume, Movie Maker recording)
  - `D:\mine\Agentics\T3_Code_Works\FindingNaresh\main\notes\ROUGH_NOTES.md` (last ~20 entries of "Assumed -> reality -> fix")
  - `D:\mine\Agentics\T3_Code_Works\FindingNaresh\main\notes\TODO.md` ("Right now")

## 3. Roles (Gemini 4 Neon, high — same setup that finished #7)
- **You (Gemini 4 Neon, high, main thread):** referee, design/propose to the user, judge results and pictures, manage notes.
- **Your builders:** fresh Gemini 4 Neon (high) children (`delegate_task`, provider `antigravity`, model `gemini-4-neon`, `thought_level` high), one small job each (~30-60 min) from its own task file in `notes/photo/`. They write game and test code in a dedicated worktree/branch (create a clean worktree from `main`, e.g. `..\photo` on branch `g17` — never work directly on `main` while building!).
- **GPT Astra 6.2 (optional reviewer):** `delegate_task`, provider `codexWork`, model `gpt-6.2-astra`, `reasoningEffort` high, `serviceTier` `default` (Standard). Use for plan/game-code reviews only if worth the time; drop if slow and say so.

## 4. The job (strict three-gate order, `game-dev` §1.2)
1. **Inspect what is already built (before proposing!):**
   - Run one short watched jump to Bessi beach / `Puzzles -> The photo` (staying behind the user's windows, muted, nothing on C:, using `main`'s existing tools) and take player-height pictures of the beach, promenade, boats, memorial, P2's photo UI, and where the jump drops the players.
   - Note honestly what works today and what is rough, missing, floating, unreadable, or repeats earlier puzzles.
2. **Gate 1 — The Proposal (to the user):**
   - Write a new section `## 8. The photo (Bessi beach): *proposed*` in `design/PUZZLE_CHANGES.md` and send a short, plain-words summary to the user:
     - What you saw in the built version (with pictures if helpful).
     - **Hardest, craziest 10 / 10 version first** (the user tones it down).
     - **Repeats flagged** against puzzles #1–#7 (e.g., #4 lookout boards used pictures/sightlines, #7 watchtower used binoculars + map — show clearly how #8 plays differently!).
     - Both players on foot, each with a real job; fun mechanics; mistakes with real consequences; realistic and simple to read; lived-in (never programmatic).
     - Your own extra ideas marked **S1, S2, ...** (yes / no each).
     - Open questions in **ONE marked block (`Your call:`)** as A / B with your pick and a short reason.
   - **WAIT for the user's answers before writing Gate 2.**
3. **Gate 2 — The Role View (after Gate 1 is accepted):**
   - One section per job title (Game designer, Level designer, Environment artist, Lighting & weather, Sound designer, Writer, UI designer, Gameplay / AI programmer, Tester), each with: what we'll do (2-4 plain bullets) + questions with picks + how it's tested, plus the test plan & rough speed/cost per part. Look pictures wait for the polish stage unless asked.
   - **WAIT for the user's OK before building.**
4. **Gate 3 — Build & Prove (after Gate 2 is agreed):**
   - Build in a dedicated worktree/branch from `main` (never directly on `main`) using fresh Gemini 4 Neon (high) children, one small job per child (~30-60 min).
   - **Make it work first, polish later:** fix only what blocks a feature or fails its checks; park non-blocking warnings/looks in `notes/POLISH.md`.
   - Every new mechanic gets its own check proved by a planted bug (`core/Plant.gd`); watch every run every few seconds; use staged resume (`StageV2` / `STAGE=1`) from the start so walk retries never replay from step 1!
   - Done = checks + plants green + one unbroken fresh recorded walk (`tools/record_walk.sh`, opening dev menu trimmed), every frame grid inspected by you, sent to the user with MM:SS timestamps and what to judge before merging into `main`.

## 5. Rules that bite here
- **Talk to the user:** plain everyday words, **NO technical detail** (no file, function, branch, commit, or tool names), **NO emoji**, every update opens with the **time left on the current task** and names the model + level; choices in ONE marked **`Your call:`** block (A / B with your pick).
- **Hourly report** on any job over an hour (3-5 plain bullets: past hour -> now -> next hour -> need from you).
- **Watch every run** while it runs; **resume from the failed step**; **test bench after 2-3 failed fixes**.
- **No merge into `main`, no push, no deletes without the user's OK** (bug fixes on `main` pushed when solved; merges into `main` pushed at once once approved). Commit by file name (`git add -- <files>`).
- **Nothing on C:.** Keep `TODO.md`, `ROUGH_NOTES.md`, `CHANGE_LEDGER.md`, `POLISH.md`, and this file's LIVE STATUS current.

# LIVE STATUS (2026-12-08 23:02 IST): CLOSED — Puzzle #8 APPROVED, MERGED into `main` (PR #7 `32591bd`), local `main` synced & compile-clean, `../photo` removed; handed off to Puzzle #9 (`notes/handoff_roses.md`)
- Gate 3 total time: **~1 h 42 min** wall time (`16:25 -> 18:07 IST`), 5 fresh Gemini 4 Neon (high) children (Job 1: 21 min `fd65eff`, Job 2: 22 min `c4175e2`, Job 3: 11 min `72afa33`, Job 4: 21 min `5b0f96d`, Job 5: 19 min `e3f790c`), 0 Claude asks, 0 GPT reviews, 0 script errors.
- Half-hour report log:
  - **16:56 IST:** Job 1 done (`fd65eff`, 21 min, visually verified); Job 2 actively building (sound effects + phone/camera/van charger edits written, entering test & screenshot pass); next half hour: verify Job 2 shots & launch Job 3 (buried sand button + puzzle logic + flash dazzle). Next report due **17:26 IST**.
  - **17:25 IST:** Jobs 2 (`c4175e2`, 22 min) and 3 (`72afa33`, 11 min) both finished and visually verified (hidden stone button 2 s click + sand puff + Five Roses smoke hand-off + permanent camera flash dazzle); Job 4 launched (10 automated checks + 10 planted-bug proofs + legacy Bessi regression check); next half hour: verify Job 4 proofs & launch Job 5 (watched co-op walk + unbroken recorded video). Next report due **17:55 IST**.
  - **17:55 IST:** Job 4 done (`5b0f96d`, 21 min: 10/10 planted bugs PROVED + legacy `beach,photo,roses` 3/3 PASS, fixed sand-to-promenade walk ramps + restored 125-136 fps); Job 5 launched, walkthrough written and trial play now running; next half hour: finish clean walkthrough, record unbroken normal-speed video, inspect frame grids, and send video to user. Next report due **18:25 IST** (unless finished sooner).
  - **18:10 IST:** Job 5 done (`e3f790c`, 19 min): unbroken 25 fps recorded take PASS (5/5 steps, 0 errors), opening F1 menu trimmed cleanly into `../photo/appdata/videos/photo_puzzle_only.mp4` (`02:05`), all 6 frame grids inspected by referee; 18:25 timer cancelled; video + timestamps sent to user for review before merge/push.
- Done: **Jobs 1–5 ALL DONE** on `../photo` branch `g17` (`e3f790c`), 10/10 planted-bug proofs PROVED, legacy `beach,photo,roses` 3/3 PASS, clean `02:05` recorded video verified end to end.
- Next action: wait for the user's review of `photo_puzzle_only.mp4` (`Your call:` A = merge `g17` into `main` + push to GitHub, B = tweak anything they spot). Note parked nits to carry into `notes/POLISH.md` on merge (`DevMenu` row 9 legacy text, optional gravel spur to car park, optional pan-while-zoomed on photo zoom, optional exterior van charger cord detail).
