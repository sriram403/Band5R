# Job J0: the shared judge (a fresh Claude builder)

## Read-only / do-not-touch (read this first)
- Work ONLY in `D:\mine\Agentics\T3_Code_Works\FindingNaresh\engine_trial\` (create it; its own local git, no
  remote; commit messages end with `Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>`). Read anything under
  `...\FindingNaresh\dev` and `...\main`, change nothing there.
- Python only: run no game, no editor, install nothing system-wide (a venv inside `engine_trial\` is fine if needed;
  nothing on C:). Start no other agent. Python heredocs and `sed -i` are blocked: use Edit / Write.
- Do NOT read or look for the "unseen edit": it isn't written yet and is not yours.
- Skills to load first, by name: testing-and-verification, first-principles-solving, project-memory.

## The job
Read `D:\mine\Agentics\T3_Code_Works\FindingNaresh\dev\notes\engine_trial\spec.md` in full (incl. the REVIEW
AMENDMENTS at the end) and `review_gpt.md` beside it (binding). Do job **J0** of spec section 6: the `engine_trial\`
folder + its git; the engine-neutral judge tools of section 3.2 with fixtures; `window_check.py` run on the TABLE
(windows per C1a leg; a yard with no window is a table bug: fix the table in the spec's terms and report it); the
launch / focus-check / CPU-sampler scripts copied and adapted for both engines (from `main\tools` / `main\tools\
method`). The amendments M1-M3 change the judge: phase- and actor-aware movement deadlines, plant proof by named
check / actor / phase, per-frame aggregates, sight maxima per player, held-item + camera-ownership + paired save /
load observations, and a missing-evidence fixture that must give UNTESTED. Every judge rule has a fixture that makes
it fail and one that makes it pass.

## Budget and report
- Cap **0.6 builder h** (the spec's 0.4 + the amendments' extra judge work, taken from the shared hour). Keep a time
  ledger in `engine_trial\LEDGER.md` (job, start, end, minutes) from the first minute: every later job adds to it.
- Last message: what exists (paths), fixture results (each rule seen failing and passing), the C1a windows found,
  anything in the spec or review you could not apply and why, minutes used.
