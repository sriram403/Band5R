# G0: equal-detail look at the two HANDOVERs (GPT Astra 6.2 high, a reviewer; ~5-10 min)

## Read-only / do-not-read (first)
- You REVIEW only: change no file except your one output file below; build nothing, run no game, run no editor.
- Do NOT open `D:\mine\Agentics\T3_Code_Works\FindingNaresh\engine_trial\edit\` (the sealed edit) or any git branch
  other than the current one.
- Skills to load first, by name: testing-and-verification, two-model-research.

## Why
Two fresh builders will each get the SAME small puzzle change, one per engine, timed. Each gets only a task file and
its yard's HANDOVER. A thinner HANDOVER would make its engine look slower for the wrong reason (spec section 5, review
M4: equal detail). The main thread fixes a thin one before its edit starts.

## Read
1. Spec section 5 (the HANDOVER template): `D:\mine\Agentics\T3_Code_Works\FindingNaresh\dev\notes\engine_trial\spec.md`
   (search "## 5.").
2. `D:\mine\Agentics\T3_Code_Works\FindingNaresh\engine_trial\godot_yard\HANDOVER.md`
3. `Z:\FindingNaresh_engine_trial\ue_yard\HANDOVER.md`
4. Spot-check against the real files they name (both yards' source, `engine_trial\judge\`), only to confirm a claim.

## Output: `D:\mine\Agentics\T3_Code_Works\FindingNaresh\dev\notes\engine_trial\handover_look_gpt.md`
- A table: template item (open / build / run a case with exact commands; file list; how to add a case step; how to
  add a check = JSONL event + judge rule; how to add a plant; tuning values and where they live; known traps) x
  engine -> present / thin / missing, with the line that shows it.
- Wrong claims you found (a command or path that doesn't match the files).
- MUST fixes per engine (only what makes the two unequal or wrong), each one line, exact text to add.
- Keep it under one page. Last message: the verdict (equal / Godot thinner / UE thinner) + the MUST list.
