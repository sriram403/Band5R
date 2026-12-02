# Task: REVIEW the H1 spec (GPT Astra 6.2, high; reviewer only)

## Read-only / do-not-touch (read this first)
- You WRITE ONE FILE: `D:\mine\Agentics\T3_Code_Works\FindingNaresh\dev\notes\engine_trial\round2\h1_review_gpt.md`.
  Read-only everywhere else. No git commands that change anything; never switch branches (the trial folder's
  `edit_godot` / `edit_ue` branches are evidence). Start nothing: no engine, editor, game, agent.
- Do not read `D:\mine\Agentics\T3_Code_Works\FindingNaresh\engine_trial\edit\` (the referee's).
- Skills: if your session offers skills by name, load testing-and-verification, two-model-research,
  first-principles-solving, game-dev. If it does not, DO NOT stop: carry on without them; every rule you need for
  this review is written in this file. Never open a skills library folder by path.
  (A first reviewer stopped here at 9:2x PM; this line replaces the old "load first" rule.)
- You review; you write no plan, spec, game code or test code.

## Read
1. The spec: `D:\mine\Agentics\T3_Code_Works\FindingNaresh\dev\notes\engine_trial\round2\h1_spec.md`.
2. Its task: `D:\mine\Agentics\T3_Code_Works\FindingNaresh\dev\notes\engine_trial\round2\plan_task.md`.
3. The agreed shape it must follow: `D:\mine\Agentics\T3_Code_Works\FindingNaresh\main\notes\brainstorm\2026-12-02_round3_gpt.md`
   (your own earlier review: P5 + the scoring paragraph) and `..._round3.md`.
4. Facts as needed: `D:\mine\Agentics\T3_Code_Works\FindingNaresh\engine_trial\report\report.md`, the yards
   (`engine_trial\godot_yard\`, `Z:\FindingNaresh_engine_trial\ue_yard\`), the judge tools in `engine_trial\`, the
   installed UE 5.8 source `Z:\app\UE5\UE_5.8\Engine\` (read-only).

## What to judge (strict; evidence = file + line, or "I think")
- **Cost:** the agreed ceiling was 1 builder hour + 0.5 h review. The planner added a shared judge job (<= 20 min) and
  estimates ~3-3.5 h wall for all of H1. The user was told ~1.5 h of usage. Cut it back: what can go, what is the
  cheapest version that still answers "does UE's AI kit build the search faster / find a cause faster"?
- **Fairness:** Godot first then UE; UE's 12-minute fallback to a hand-written loop (does that still test UE's kit?);
  the "much sooner" line (UE <= half of Godot's time AND >= 3 min faster AND the recorder on the cause path).
- **Can it fail:** each check's planted bug; the 2.9 s cover margin; the 15 m range with knocks at ~12 m / ~18 m.
- **The blind diagnosis:** is a "wrong hearing range" fault a fair probe of the recorders, or does reading source win
  in both (then the diagnosis tells us nothing)? A sharper fault kind that the recorders would really help with?
  How secrecy is kept (copies without git history, auto-loaded notes).
- Unchecked UE facts marked "I think" in the spec: check what you can in the installed source.
Per item: KEEP / CHANGE (exact new text) / CUT, with the miss it guards against and its cost in minutes.

## Write `h1_review_gpt.md`
MUST changes (exact text), SHOULD, NIT; the new cost total; your verdict: BUILD AS AMENDED / REWORK. Budget ~20 min.
Final reply: three lines: the file path, the verdict, the new cost total.
