# Hand-over: puzzle #9, The Five Roses at Bessi beach (2026-12-08)

**The user picked A, A (2026-12-08 23:00 IST): Puzzle #8 ("The photo") is merged via PR #7 (`32591bd`), `../photo` removed, and Puzzle #9 ("The Five Roses" at Bessi beach) is the next part of the game, in its own fresh Gemini 4 Neon (high) thread.**

## 1. Load these skills FIRST (before reading project files or doing any work)
Full paths:
- `D:\mine\Agentics\Skills\skills\project-memory\SKILL.md` (notes, one fresh child per small job, **half-hour** plain-words report, always name launcher path)
- `D:\mine\Agentics\Skills\skills\game-dev\SKILL.md` (§1.2 three-gate proposal -> role view -> build; §1.3 hand-over with clickable launcher path; §2 design principles; §3 make it work first)
- `D:\mine\Agentics\Skills\skills\testing-and-verification\SKILL.md` (watch every run, resume from failed step, planted bugs, video check)
- `D:\mine\Agentics\Skills\skills\first-principles-solving\SKILL.md` (core problem, delete before adding, loops -> brainstorm)
- `D:\mine\Agentics\Skills\skills\me\SKILL.md` (plain words, no technical detail to user — except clickable launcher/file paths to test — no emoji, A / B choices in one marked block)
Catalog of the rest: `D:\mine\Agentics\Skills\README.md`.

## 2. What is true now
- `main` (`D:\mine\Agentics\T3_Code_Works\FindingNaresh\main`, branch `main`) is clean, compiles with 0 script errors, and is synced with GitHub (`origin/main`, PR #7 merged).
- Puzzles done and pushed: #1 water works, #2 windmill, #3 barn maze, #4 lookout boards, #5 ramp jump, #6 ghat pace notes, #7 coast watchtower, **#8 The photo at Bessi beach** (PR #7 merged 2026-12-08, 10/10 planted-bug proofs PROVED, clean `02:05` recorded video, user play-tested `"all good"`).
- **Next puzzle: #9 The Five Roses (at Bessi beach, right after #8's buried stone button clicks and rolls white smoke in off the sea).**
  - Scope of #9: the Five Roses rising out of the smoke on the dune (`ROSE_CENTRE`), the puzzle to open all five roses, meeting **Naresh** inside the fifth rose, and the **Evidence** beat (found, never spelled out: footprints, second rolled sleeping bag with shop tag, tripod camera with 10 s self-timer, notebook's `"~~I~~ we"`).
  - Keep **#10 (The store shutter / N1)** and **#11 (The upturned boat / N2)** (`BessiTasks.gd`) separate while noting how #9 hands cleanly into them!
- Existing first-build code in `main`:
  - `FindingNaresh/scripts/world/Roses.gd` (sunk roses, rolling sea smoke, rising animation, 5 carved plaques in travel order `windmill -> water -> bridge -> wave -> star`, fifth bloom lowering, Naresh sitting inside)
  - `FindingNaresh/scripts/world/Evidence.gd` (camp inside/by fifth rose: sleeping bag, unopened spare sleeping bag with price tag, tripod camera with 10 s timer, notebook, single trail of footprints from `photo_spot` to camp, Naresh packing)
  - `FindingNaresh/scripts/world/Bessi.gd` (recently rebuilt in #8! Has the invisible buried stone button under `naresh_photo_spot` that sets `photo_spot = true` and wakes `Roses.gd`, plus `photo_spot`, `naresh_photo_spot`, lived-in beach)
  - `FindingNaresh/scripts/naresh/Naresh.gd` (Naresh character & commands)
  - `FindingNaresh/scripts/dev/DevMenu.gd` (`PUZZLES` row 9 `"The Five Roses"` — **note parked nit from #8:** row 9 still points at `"photo"` / `"photo_spot"` with legacy blurb `"Stand on the photo spot facing the memorial..."`, which no longer auto-triggers after #8's buried stone button! Fix row 9 cleanly in #9!)
- Design sources (read before proposing):
  - `D:\mine\Agentics\T3_Code_Works\FindingNaresh\main\CLAUDE.md` / `AGENTS.md` (all project rules)
  - `D:\mine\Agentics\T3_Code_Works\FindingNaresh\main\design\BEAT_CHART.md` (26:30–28:30: smoke rolls in -> Five Roses rise -> open in travel order -> meet Naresh -> evidence there was never a friend)
  - `D:\mine\Agentics\T3_Code_Works\FindingNaresh\main\design\BESSI.md` (decisions 1–4: travel order symbols, evidence shown never spelled out, no friend ever existed)
  - `D:\mine\Agentics\T3_Code_Works\FindingNaresh\main\design\PUZZLE_CHANGES.md` (see #7 and #8 as reference format for Gate 1 + Gate 2 + Gate 3; check #1–#8 so #9 repeats NONE of them! Note #5 lift bridge was CUT and replaced by the ramp jump — check whether the `"bridge"` rose carving still fits or should match the real journey!)
  - `D:\mine\Agentics\T3_Code_Works\FindingNaresh\main\design\PUZZLES.md`
  - `D:\mine\Agentics\T3_Code_Works\FindingNaresh\main\notes\TESTING_METHOD.md`
  - `D:\mine\Agentics\T3_Code_Works\FindingNaresh\main\notes\ROUGH_NOTES.md` (last ~20 mistake-log entries)
  - `D:\mine\Agentics\T3_Code_Works\FindingNaresh\main\notes\TODO.md` ("Right now")

## 3. Roles (Gemini 4 Neon, high — same clean 5-job flow that finished #8 in ~1 h 42 min)
- **You (Gemini 4 Neon, high, main thread):** referee, design/propose to the user, inspect EVERY screenshot & video frame grid critically, manage notes.
- **Your builders:** fresh Gemini 4 Neon (high) children (`delegate_task`, provider `antigravity`, model `gemini-4-neon`, `thought_level: "high"`), one small job each (~20–45 min) from its own task file in `notes/roses/`. Build in a dedicated clean worktree/branch from `main` (e.g. `..\roses`, branch `g18`, with `tools/godot` + `FindingNaresh/.godot` copied — NEVER work directly on `main` while building!).
- **GPT Astra 6.2 (optional reviewer):** only if a design/code question really needs a second opinion; drop if slow.

## 4. The job (strict three-gate order, `game-dev` §1.2)
1. **Inspect what is already built (before proposing!):**
   - Run one short watched live look at Bessi's Five Roses + Evidence (`Roses.gd`, `Evidence.gd`, `DevMenu -> Story -> roses` / `naresh` / `look_around`, staying behind windows, muted, nothing on C:, clean `--quit`) and take player-height pictures of the dune plaza, the rising smoke & Five Roses, all 5 carvings, opening sequence + wrong-order reset, the fifth bloom with Naresh, and his camp evidence (footprints, sleeping bags, tripod camera, notebook).
   - Note honestly what works today and what is rough, floating, unreadable, broken by #8's new buried button (e.g. `Puzzles -> The Five Roses` jump), mismatched with the actual journey (`bridge` symbol vs ramp jump!), or solo/trivial/repeating #1–#8.
2. **Gate 1 — The Proposal (to the user):**
   - Write `## 9. The Five Roses (Bessi beach): *proposed*` in `design/PUZZLE_CHANGES.md` and send a short, plain-words summary (with 1–2 pictures of what's built today, repeats flagged against #1–#8, hardest 10 / 10 version first, both players busy on foot with real mistakes & consequences, S1–S4 extra ideas, ONE marked `Your call:` A/B block with picks).
   - **WAIT for the user's answers before writing Gate 2.**
3. **Gate 2 — The Role View (after Gate 1 is accepted):**
   - One section per job title (what we'll do + numbered questions with picks + how it's tested) + test plan & speed table + rough build time. Look polish waits for the polish stage.
   - **WAIT for the user's OK before building.**
4. **Gate 3 — Build & Prove (after Gate 2 is agreed):**
   - Build in a dedicated worktree (`..\roses`, branch `g18`) via fresh small Gemini 4 Neon (high) children (~20–45 min each).
   - Make it work first, polish later; park non-blocking nits in `notes/POLISH.md`.
   - Prove every new mechanic with its own check + planted bug (`Plant.gd`, every plant FAILING only its named check, clean PASS) + verify #8's `photo8_world` / `photo8_mech` and `beach,photo,roses` stay green!
   - Record one unbroken fresh 25 fps walk (`tools/record_walk.sh`, opening F1 menu trimmed), inspect EVERY frame grid yourself, and send the video + `MM:SS` timestamps + **the exact clickable `Play.bat` path in `..\roses` and a short plain play-test guide** to the user before any PR/merge!

## 5. Rules that bite here
- **Talk to the user:** plain everyday words, **NO technical detail** (no file, function, branch, commit, or tool names) — **EXCEPT always give the exact clickable launcher / folder path (`Play.bat`) to play-test what you built!** — **NO emoji**, every update opens with **time left on the current task** + model & level, choices in ONE marked **`Your call:`** block (A / B + pick).
- **Half-hour report while working** (the user's rule, 2026-12-08): every **30 minutes** on any job over 30 min, 3–5 plain bullets (`Past half hour -> Now -> Next half hour -> Need from you`). Use `schedule` (1800 s) so you never miss it!
- **Watch every run** while it runs; **resume from the failed step**; **test bench after 2–3 failed fixes**.
- **No merge into `main`, no push, no deletes without user OK** (PRs or approved merges pushed cleanly with `Co-Authored-By`). Commit by file name (`git add -- <files>`).
- **Nothing on C:.** Keep `TODO.md`, `ROUGH_NOTES.md`, `CHANGE_LEDGER.md`, `POLISH.md`, and this file's LIVE STATUS current.

# LIVE STATUS (2026-12-09 20:59 IST): Puzzle #9 ("The Five Roses") BUILT, 12/12 PROVED & RECORDED on `roses_neon` (`g18-neon`) — waiting for user review before merge/push
- Chosen build (user picked `neon` after Steps 1–2 A/B vs Claude Opus 5.5 high in `..\roses`): `D:\mine\Agentics\T3_Code_Works\FindingNaresh\roses_neon`, branch `g18-neon`, launcher `D:\mine\Agentics\T3_Code_Works\FindingNaresh\roses_neon\Play.bat`.
- Total active build time across 4 fresh Gemini 4 Neon (high) jobs: **~1 h 19 min** (Step 1: 22 min `fec934d`, Step 2: 18 min `8fb969f`, Job 3: 17 min `8705eee`, Job 4: 22 min `a0508b2`).
- Verification: 0 SCRIPT ERRORs; **12/12 planted-bug proofs PROVED** (`tools/method/prove_roses9.py`); `roses,evidence,bessi_jumps` **50/50 PASS** (95–103 fps solo); `photo8_world,photo8_mech,shutter,boat` **28/28 PASS** (0 regressions); unbroken fresh 25 fps recorded walk `appdata/videos/roses_puzzle_only.mp4` (`01:58.6`, 5/5 steps PASS, 0 joins, all 5 contact-sheet grids inspected).
- Next action: wait for the user's review of `roses_puzzle_only.mp4` and optional play-test (`Your call:` A = merge `g18-neon` into `main` + push to GitHub, B = tweak anything spotted). Also confirm whether to remove `..\roses` / `..\roses_neon` worktrees after merge (never delete without user OK!).
