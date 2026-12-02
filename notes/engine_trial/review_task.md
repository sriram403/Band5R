# Task: REVIEW the engine-trial spec (GPT reviewer)

## Read-only / do-not-touch (read this first)
- You WRITE ONE FILE: `D:\mine\Agentics\T3_Code_Works\FindingNaresh\dev\notes\engine_trial\review_gpt.md`. Edit
  nothing else, build nothing, run no game or editor, install nothing, start no other agent, commit nothing. Load no
  skills.
- You may read code and notes under `D:\mine\Agentics\T3_Code_Works\FindingNaresh\dev` and `...\main`, and the UE
  install at `Z:\app\UE5\UE_5.8` (read only), plus public docs.

## What to review
`D:\mine\Agentics\T3_Code_Works\FindingNaresh\dev\notes\engine_trial\spec.md`, written by a fresh Claude planner from
`plan_task.md` (same folder: the why and the agreed shape). The shape came from a brainstorm where you and Claude
agreed: `main\notes\brainstorm\2026-12-02_round2.md` + your `..._round2_gpt.md`. Toolchain state: the user cleared
C: and a Visual Studio update + Windows SDK install is running now; the UE builder's first step is a toolchain
preflight with a no-C++ fallback.

## Your review (short)
- Does the spec follow the agreed shape (same yard from one table, C1-C3, the unseen edit timed + swapped, co-op
  basics, ~6 h caps, decision rule)? Anything that drifted.
- Each job and each big piece: KEEP / SIMPLIFY / CUT, with the miss it guards against, and hours saved.
- Fairness: anything that tilts the result towards one engine (inputs, defaults, the planner's own rules, the order
  of the unseen edit, two different builders).
- The planner's "I think" UE facts: check what you can (UE source / config / docs), say right / wrong / unknown.
- Can every case FAIL (a planted failure each)? Is "untested" handled honestly?
- Your final list of MUST changes (each with why), then SHOULD, then NIT.

End with one line: DONE + your file path. About 20 minutes.
