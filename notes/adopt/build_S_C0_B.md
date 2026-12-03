# Task: BUILD parts S + C0 + B of the adoption (builder 1 of 3, a fresh Claude child)

Written by the main thread (referee), 2026-12-03. You are a fresh Claude Opus 5.5 (high), work account. One job, then
stop: parts S, C0 and B only. Parts A and C are later builders' jobs.

## 0. Read-only / do-not-touch (read this first)
- You work in a NEW copy you make in part S: `D:\mine\Agentics\T3_Code_Works\FindingNaresh\adopt`, branch `adopt`
  (from `g16`). All your commits go there. No push, no merge into `g16` or `main`, no other branch.
- Read only, never change: `...\FindingNaresh\main` (except: nothing), `...\dev` (branch `g16`; it has another
  thread's uncommitted meter / tscale logs: leave them), `...\nav1`, `...\rs2`.
- Do not read `D:\mine\Agentics\T3_Code_Works\FindingNaresh\extras\`, `...\engine_trial\`, `...\diag_h1\`.
- Python heredocs, `cat >>` and `sed -i` are blocked or break: use the Write / Edit tools (a patch = a .py file
  written with Write).
- Start no other agent. Game code (anything under `FindingNaresh/` outside `scripts/dev/` and `scripts/core/Plant.gd`)
  is NOT changed in this job: parts S, C0 and B are test tools only. Found a game bug? Picture + log line in your
  report, not a fix.
- Kill processes by EXACT pid only, never "match the command line and kill" in one command; exclude your own shell.
- Skills to load FIRST, by name (the Skill tool): testing-and-verification, game-dev, first-principles-solving,
  project-memory.

## 1. The job
The spec: `D:\mine\Agentics\T3_Code_Works\FindingNaresh\main\notes\adopt\adopt_spec.md`. Read §0-4, §8-10 and
**§12 REVIEW AMENDMENTS (binding: where the spec and the review differ, the review wins)**, and the review itself:
`...\main\notes\adopt\adopt_review_gpt.md` ("Build and proof decisions": its rows S, C0, B1-B5 and "B review gaps"
are your acceptance text, word for word; "What the source establishes" corrects four facts in the spec).
Build, in this order (R23):
1. **S** (spec §2 + R1 / F5): make the copy (`git worktree add ..\adopt -b adopt g16` from `main`'s repo; copy
   `tools/godot` from `dev`), the merges (`nav1`, `rs2`, cherry-pick `main`'s `88f5394`: in the `until` loop take
   main's line), the compile check, `untilfail` PROVED in `adopt`, the placement baseline, the offline positive +
   negative selection. Record actual commit ids.
2. **C0** (spec §3 + R2): the snag hook first (the picture and every touching body IN THE SNAG TICK), then ONE watched
   fresh `tower` run on the unchanged game. While it runs, change no file it loads (tools, scripts, walk files): do
   B's offline work in files it doesn't load, or wait. Report n honestly ("2 / 2", never "always"), the step, the
   spot, the blocker, the snag picture (piece / ground / mixed-unknown).
3. **B** (spec §4 + R3-R9): B3 (stop / end line) and B4 (evidence kept) FIRST, then B1, B2, B5, the review gaps (R9).
   B3 and B4 are pure tool bug fixes: each its own commit touching only tool files, named in your report and the
   ledger, so the referee can bring them to `main`.
Every check: its plant makes it FAIL, the clean run PASSES; add each to `tools/method/v8_manifest.json` /
`prove_v8.py` and `notes/CHANGE_LEDGER.md` (in `adopt`). Mistakes -> `notes/ROUGH_NOTES.md` mistake log at once.

## 2. Rules (the user's, from `main\CLAUDE.md`)
- **Watch every run every few seconds** (step, movement, errors); off plan -> stop it, look, write it down. Never only
  read the end. A failed walk resumes from the failed step (save points), never step 1 for a fix after it.
- Debug from pictures; look at every picture you cite, critically. After 2-3 failed fixes on one issue: a bench.
- Note the CPU load beside every timing (`tools/method/cpu_sampler.ps1`).
- Commit by name (`git add <file>`, read `git diff --cached --stat`); messages end with
  `Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>`.
- A loop (each run finds something -> fix -> run) past 3 rounds on one item: stop and report.

## 3. Budget (the user's usage is scarce)
- Estimate (the review, R24): S + C0 0.4-0.7 h / 11-18 game min; B 1.5-2.5 h / 16-24 game min, plus the review gaps
  0.3-0.6 h / 2-5 min. Tally game minutes per run in your result page.
- **Hard caps:** S 5 game min, C0 15, B 28; builder time 4 h in all. At 80 % of any cap: stop, write the report.
- **Checkpoints (one line each in the result page, keep going):** after S; after C0 (the n answer + the snag picture);
  after B3 + B4.
- The referee runs a game meter on the `adopt` copy and watches it.

## 4. Report
The result page `D:\mine\Agentics\T3_Code_Works\FindingNaresh\adopt\notes\adopt\adopt_result_S_C0_B.md` in the spec's
§9 template (per item: works Y / N / UNRESOLVED, the check, its plant FAIL + clean PASS with run ids, game min, CPU;
pictures named and looked at; not tested; changes from the spec and why; game bugs seen; mistake-log and ledger
entries; the commits for `main`). Commit it. Your last message, short: what works, what doesn't, the C0 answer, game
minutes and builder time used, the commits for `main`.
