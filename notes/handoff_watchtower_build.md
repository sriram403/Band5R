# Hand-over: puzzle #7, the coast watchtower: the BUILD, from job 3 on (2026-12-01, ~6:40 PM)

The design is agreed and half built. This thread carries the build to the end: job 3 (resumed), job 4 (walk +
recording), the reviews, the video for the user.

## Skills to load first
me, project-memory, game-dev, testing-and-verification, first-principles-solving, two-model-research,
brainstorm-together.

## What is true now
- Design: `design/PUZZLE_CHANGES.md` §7 (the user's answers rounds 1-4; agreed, LEAN build). The build plan:
  `../dev/notes/watchtower/spec.md` with its last section "REVIEW AMENDMENTS" (overrides the rest), the GPT review
  `../dev/notes/watchtower/review_gpt.md`.
- Built on branch `g16` in `D:\mine\Agentics\T3_Code_Works\FindingNaresh\dev` (NOT merged into main):
  - job 1 (L0-L2: jump, place, keeper's round): `job1_report.md`.
  - job 2 (L3-L5 + L7: mist, beams, boxes, map drop, box your partner): `job2_report.md`.
  - job 3 step 0 committed (`5048c78`): L4 plants 6/6 proved; the head above the box fixed + proved; the carried box
    in the keeper's hands (picture check). Then **the user stopped all tasks (~6:35 PM)**.
  - **Uncommitted job-3 work sits in `../dev`** (Plant.gd, Creature.gd, PlayTest.gd, Carryable.gd, PlayerRig.gd,
    CoastWatch.gd, tools/method/prove_cw.py): probably the ramp-window plant / L6 start. Not looked at.
  - Not ours in `../dev` (leave alone): `notes/tscale/*`, `meter_held_build*.log`, `nextprompt.txt`, `notes/focus/`,
    `notes/speed_research/held5*_proof/`, `notes/speed_research/trial3_blind/`.
- The user's decisions in this build: LEAN scope; the video = ONE CLEAN run, no mistakes and no mistake clips (put it
  in job 4's task file; it overrides the amendment's "short 1x clips"); the sea down Beach Road accepted; the hides'
  look and "the map turns up at the pile" wait for the polish stage (`../dev/notes/POLISH.md`).
- **Accounts (the user, 2026-12-01): children use whichever account has usage left**, personal (`claudeAgent`) or
  work (`claudeWork`); check before every launch, one out -> the other at once (`project-memory` §0). Job 3 ran on
  work (fresh at 6:01 PM); the personal account ran job 2 (4:50-5:55 PM).

## The job, in order
1. Load the skills, read `CLAUDE.md`, this file, `notes/TODO.md` "Right now", the mistake log's last entries.
2. Look at the uncommitted job-3 diff in `../dev` (`git diff`): note in a line what it is. Then start a FRESH job-3
   child (`delegate_task`, Claude Opus 5.5, effort high, fastMode false, whichever account has usage) from
   `../dev/notes/watchtower/build_job3.md`, telling it: step 0a, 0c, 0d are done (`5048c78`); the uncommitted diff is
   the stopped builder's (keep what is sound, drop the rest, say which); carry on from 0b (ramp window), then L6, L8,
   L9, L10, edges. One child per job (never reuse one).
3. When it reports: look at its pictures yourself (from where a player stands), fix-list anything wrong into the next
   job. Then write `build_job4.md` (the remaining proofs, the walk, ONE clean recorded run at fresh start) and start it.
4. Then: results reviewed by GPT Astra 6.2 high (Standard tier, `serviceTier: "default"`, work account `codexWork`)
   and a fresh Claude auditor; the recorded walk watched by you and sent with times + what to judge. Merge into main
   only with the user's OK on the video (features wait for the user's look).
5. Update `notes/TODO.md` "Right now" after each sub-step; ledger + rough notes as things land.

## Rules that bit in this thread
- Every update opens with the time left ("~5 h left: ..."), short, plain, no emoji, no technical detail, questions in
  one marked A / B block with your pick. Build your pick, never wait (except merges and deletes).
- Say the cost of each step first; the user's usage is scarce.
- Python heredocs that write files are blocked by a guard: use Edit / Write.
